"""
test_inference.py
KarsaBahan — Smoke test for exported TFLite embedding model

Run AFTER export_tflite.py:
    python ml/scripts/test_inference.py

Model I/O (split architecture):
  Input:  int32[1, 16]  — token indices (JS tokenizer handles text → indices)
  Output: float32[1, 32] — L2-normalized embedding

Verifies:
  1. Model loads without crash
  2. Input token array produces a valid 32-dim float embedding
  3. Cosine similarity: same-item token pairs score > threshold
"""

import json
import numpy as np

try:
    import tensorflow as tf
    Interpreter = tf.lite.Interpreter
except ImportError:
    from tflite_runtime.interpreter import Interpreter

TFLITE_PATH   = "models/karsabahan_semantic.tflite"
VOCAB_PATH    = "models/vocab.json"
SEQ_LENGTH    = 16

THRESHOLD_SAME  = 0.50   # same-item pairs must exceed this (post-quantization tolerance)
THRESHOLD_CROSS = 0.40   # cross-domain pairs should be below this


def cosine_similarity(a: np.ndarray, b: np.ndarray) -> float:
    a = a / (np.linalg.norm(a) + 1e-9)
    b = b / (np.linalg.norm(b) + 1e-9)
    return float(np.dot(a, b))


def load_vocab(path: str) -> dict:
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def tokenize(text: str, vocab: dict, seq_length: int = SEQ_LENGTH) -> np.ndarray:
    """Mirror of JS Tokenizer.ts: lowercase, split, lookup vocab index, pad/truncate."""
    words = text.lower().split()
    indices = [vocab.get(w, 0) for w in words]  # 0 = OOV/<pad>
    # Pad or truncate to fixed length
    if len(indices) >= seq_length:
        indices = indices[:seq_length]
    else:
        indices = indices + [0] * (seq_length - len(indices))
    return np.array([indices], dtype=np.int32)  # shape (1, SEQ_LENGTH)


def run_inference(interp: Interpreter, tokens: np.ndarray) -> np.ndarray:
    input_details  = interp.get_input_details()
    output_details = interp.get_output_details()
    interp.set_tensor(input_details[0]["index"], tokens)
    interp.invoke()
    return interp.get_tensor(output_details[0]["index"])[0]  # shape (32,)


def run_tests(interp: Interpreter, vocab: dict):
    test_cases = [
        # (text_a, text_b, relation, should_be_similar)
        ("elec esp32 devkit",  "elec esp32 38pin",       "same-item  (positive)", True),
        ("elec arduino uno",   "elec arduino r3",         "same-item  (positive)", True),
        ("elec sensor dht22",  "elec sensor suhu dht22",  "same-item  (positive)", True),
        ("elec esp32",         "mek pipa pvc",            "cross-domain (negative)", False),
        ("kim resin uv",       "mek baut m3",             "cross-domain (negative)", False),
        ("kim ferrofluid",     "elec servo sg90",         "cross-domain (negative)", False),
    ]

    THRESHOLD_SAME  = 0.80
    THRESHOLD_CROSS = 0.55

    print(f"\n{'Input A':<25} {'Input B':<25} {'Score':>7}  {'Relation':<30} {'Result'}")
    print("-" * 105)
    all_passed = True

    for a, b, relation, should_be_similar in test_cases:
        tok_a = tokenize(a, vocab)
        tok_b = tokenize(b, vocab)
        emb_a = run_inference(interp, tok_a)
        emb_b = run_inference(interp, tok_b)
        score = cosine_similarity(emb_a, emb_b)

        if should_be_similar:
            passed = score >= THRESHOLD_SAME
        else:
            passed = score < THRESHOLD_CROSS

        status = "✓ PASS" if passed else "✗ FAIL"
        if not passed:
            all_passed = False
        print(f"{a:<25} {b:<25} {score:>7.4f}  {relation:<30} {status}")

    print("-" * 105)
    print(f"\n{'[ALL TESTS PASSED ✓]' if all_passed else '[SOME TESTS FAILED — inspect thresholds or retrain]'}")
    return all_passed


if __name__ == "__main__":
    print(f"[load] Loading vocab: {VOCAB_PATH}")
    vocab = load_vocab(VOCAB_PATH)
    print(f"[load] Vocab size: {len(vocab)}")

    print(f"[load] Loading TFLite model: {TFLITE_PATH}")
    interp = Interpreter(model_path=TFLITE_PATH)
    interp.allocate_tensors()

    inp = interp.get_input_details()[0]
    out = interp.get_output_details()[0]
    print(f"[info] Input:  shape={inp['shape']}, dtype={inp['dtype']}")
    print(f"[info] Output: shape={out['shape']}, dtype={out['dtype']}")

    # Basic smoke test
    sample_tokens = tokenize("esp32", vocab)
    embedding = run_inference(interp, sample_tokens)
    assert embedding.shape == (32,), f"Expected dim 32, got {embedding.shape}"
    assert not np.all(embedding == 0), "All-zero embedding — model did not train"
    norm = np.linalg.norm(embedding)
    assert 0.98 <= norm <= 1.02, f"Expected L2 norm ~1.0, got {norm:.4f}"
    print(f"[ok]   Embedding for 'esp32': dim={embedding.shape}, norm={norm:.4f}")

    run_tests(interp, vocab)
