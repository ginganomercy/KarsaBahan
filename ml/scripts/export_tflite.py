"""
export_tflite.py
KarsaBahan — Export embedding-only sub-model to TFLite

Architecture (split model):
  JS side (Tokenizer.ts)   → text → int32[SEQ_LENGTH] using vocab.json
  TFLite side (this model) → int32[SEQ_LENGTH] → float32[32] embedding

Why split: TextVectorization uses RaggedTensors which TFLite cannot run.

Run AFTER train_model.py:
    python ml/scripts/export_tflite.py

Input:  models/karsabahan_semantic.keras
Output: models/karsabahan_semantic.tflite  (target: < 2MB)
"""

import os
import numpy as np
import tensorflow as tf

MODEL_IN      = "models/karsabahan_semantic.keras"
TFLITE_OUT    = "models/karsabahan_semantic.tflite"
SEQ_LENGTH    = 16
MAX_TOKENS    = 5000
EMBED_DIM     = 32
SIZE_LIMIT_MB = 2.0


# ──────────────────────────────────────────────
# Custom layer (must match train_model.py)
# ──────────────────────────────────────────────
class L2Normalize(tf.keras.layers.Layer):
    def call(self, x):
        return tf.math.l2_normalize(x, axis=1)
    def get_config(self):
        return super().get_config()


# ──────────────────────────────────────────────
# Extract embedding-only sub-model
# Skips TextVectorization — JS handles tokenization via vocab.json
# Input:  int32 token indices (1, SEQ_LENGTH)
# Output: float32 L2-normalized embedding (1, EMBED_DIM)
# ──────────────────────────────────────────────
def build_embedding_submodel(full_model: tf.keras.Model) -> tf.keras.Model:
    token_input     = tf.keras.Input(shape=(SEQ_LENGTH,), dtype=tf.int32, name="token_ids")
    embedding_layer = full_model.get_layer("embedding")
    pooling_layer   = full_model.get_layer("global_average_pooling1d")
    dense1_layer    = full_model.get_layer("dense")
    dense2_layer    = full_model.get_layer("dense_1")
    l2_layer        = full_model.get_layer("l2_normalize")

    x = embedding_layer(token_input)
    x = pooling_layer(x)
    x = dense1_layer(x)
    x = dense2_layer(x)
    x = l2_layer(x)
    return tf.keras.Model(inputs=token_input, outputs=x, name="karsabahan_embedding")


# ──────────────────────────────────────────────
# Convert
# ──────────────────────────────────────────────
def convert():
    print(f"[load] Loading full model from {MODEL_IN}")
    full_model = tf.keras.models.load_model(
        MODEL_IN,
        custom_objects={"L2Normalize": L2Normalize},
    )

    print("[extract] Building embedding-only sub-model (no TextVectorization) ...")
    sub_model = build_embedding_submodel(full_model)
    sub_model.summary()

    print("[convert] Converting to TFLite (dynamic-range quantization) ...")
    converter = tf.lite.TFLiteConverter.from_keras_model(sub_model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    # Pure TFLite ops only — no SELECT_TF_OPS needed without TextVectorization
    converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS]
    tflite_model = converter.convert()

    os.makedirs(os.path.dirname(TFLITE_OUT), exist_ok=True)
    with open(TFLITE_OUT, "wb") as f:
        f.write(tflite_model)

    size_mb = os.path.getsize(TFLITE_OUT) / (1024 * 1024)
    ok = size_mb <= SIZE_LIMIT_MB
    print(f"\n[done] Saved → {TFLITE_OUT}")
    print(f"[size] {size_mb:.3f} MB  (limit: {SIZE_LIMIT_MB} MB)")
    print(f"[{'OK' if ok else 'WARN'}]   {'Within size budget ✓' if ok else 'Exceeds limit!'}")

    # Print I/O details for Tokenizer.ts reference
    interp = tf.lite.Interpreter(model_content=tflite_model)
    interp.allocate_tensors()
    inp = interp.get_input_details()[0]
    out = interp.get_output_details()[0]
    print(f"\n[signature] Input:  name={inp['name']}, shape={inp['shape']}, dtype={inp['dtype']}")
    print(f"[signature] Output: name={out['name']}, shape={out['shape']}, dtype={out['dtype']}")
    print("\nNext step: run test_inference.py")


if __name__ == "__main__":
    convert()
