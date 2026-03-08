"""
train_model.py
KarsaBahan — Semantic Similarity Model Training
Domain: Elektronika (ESP32/IoT), Mekanik (konstruksi), Kimia (ferrofluid/resin)

Run:
    python ml/scripts/train_model.py

Output:
    ml/models/karsabahan_semantic.keras
    ml/models/vocab.json
"""

import os
import sys
import json
import csv
import random
import numpy as np
import tensorflow as tf
from tensorflow.keras import layers, Model
import matplotlib.pyplot as plt

# Force UTF-8 on Windows (prevents cp1252 UnicodeEncodeError during model.save)
os.environ.setdefault("PYTHONUTF8", "1")
if sys.stdout.encoding.lower() != "utf-8":
    sys.stdout.reconfigure(encoding="utf-8")

# ──────────────────────────────────────────────
# CONFIG — all thresholds explicit, never guessed
# ──────────────────────────────────────────────
DATA_PATH     = "data/karsabahan_training_data.csv"
MODEL_OUT     = "models/karsabahan_semantic.keras"
VOCAB_OUT     = "models/vocab.json"

MAX_TOKENS    = 5000      # vocabulary size cap
SEQ_LENGTH    = 16        # fixed padding length
EMBED_DIM     = 32        # embedding dimension (low → small model)
EPOCHS        = 50
BATCH_SIZE    = 64
MARGIN        = 0.8       # contrastive loss margin — higher = stronger push on negatives
TRAIN_SPLIT   = 0.8
SEED          = 42

# Domain prefix map — injected into text to give model domain signal
DOMAIN_PREFIX = {"Elektronika": "elec", "Mekanik": "mek", "Kimia": "kim"}

tf.random.set_seed(SEED)
random.seed(SEED)
np.random.seed(SEED)


# ──────────────────────────────────────────────
# 1. LOAD & PARSE DATASET
# ──────────────────────────────────────────────
def sanitize(text: str) -> str:
    """Strip non-ASCII chars so Windows cp1252 never sees Ω, µ, etc."""
    return text.encode("ascii", errors="ignore").decode("ascii").strip()


def load_dataset(path: str) -> list[dict]:
    records = []
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            domain  = row["domain"].strip()
            prefix  = DOMAIN_PREFIX.get(domain, "unk")
            aliases = [sanitize(a) for a in row["aliases"].split(",") if a.strip()]
            # Prepend domain prefix so model learns domain-aware embeddings
            canonical_raw = sanitize(row["canonical_name"])
            records.append({
                "canonical": f"{prefix} {canonical_raw}",
                "domain":    domain,
                "unit":      row["unit"].strip(),
                "aliases":   [f"{prefix} {a}" for a in aliases if a],
            })
    print(f"[data] Loaded {len(records)} items")
    return records


# ──────────────────────────────────────────────
# 2. BUILD CONTRASTIVE PAIRS
#    Positive pair: (canonical, alias_of_same_item)
#    Negative pair: (canonical, alias_of_different_item)
# ──────────────────────────────────────────────
def build_pairs(records: list[dict]) -> tuple[list, list, list[int]]:
    anchors, comparisons, labels = [], [], []

    for i, rec in enumerate(records):
        canonical = rec["canonical"]

        # Positives: canonical ↔ each alias
        for alias in rec["aliases"]:
            anchors.append(canonical)
            comparisons.append(alias)
            labels.append(1)
            # Symmetric: alias ↔ alias
            if len(rec["aliases"]) > 1:
                other = random.choice([a for a in rec["aliases"] if a != alias])
                anchors.append(alias)
                comparisons.append(other)
                labels.append(1)

        # Cross-domain negatives (easy negatives)
        cross_domain = [
            r for j, r in enumerate(records)
            if j != i and r["domain"] != rec["domain"]
        ]
        for _ in range(min(6, len(cross_domain))):
            neg = random.choice(cross_domain)
            anchors.append(canonical)
            comparisons.append(random.choice([neg["canonical"]] + neg["aliases"]))
            labels.append(0)

        # Same-domain hard negatives (harder — different item, same domain)
        same_domain = [
            r for j, r in enumerate(records)
            if j != i and r["domain"] == rec["domain"]
        ]
        for _ in range(min(4, len(same_domain))):
            neg = random.choice(same_domain)
            anchors.append(canonical)
            comparisons.append(neg["canonical"])
            labels.append(0)

    pos = sum(labels)
    print(f"[pairs] Total: {len(labels)} | Positives: {pos} | Negatives: {len(labels)-pos}")
    return anchors, comparisons, labels


# ──────────────────────────────────────────────
# 3. TEXT VECTORIZATION
# ──────────────────────────────────────────────
def build_vectorizer(all_texts: list[str]) -> layers.TextVectorization:
    vectorizer = layers.TextVectorization(
        max_tokens=MAX_TOKENS,
        output_mode="int",
        output_sequence_length=SEQ_LENGTH,
        standardize="lower_and_strip_punctuation",
    )
    vectorizer.adapt(all_texts)
    print(f"[vocab] Vocabulary size: {len(vectorizer.get_vocabulary())}")
    return vectorizer


def export_vocab(vectorizer: layers.TextVectorization, path: str):
    vocab = vectorizer.get_vocabulary()
    word_index = {word: idx for idx, word in enumerate(vocab)}
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(word_index, f, ensure_ascii=False, indent=2)
    print(f"[vocab] Saved to {path} ({len(word_index)} tokens)")


# ──────────────────────────────────────────────
# 4. SIAMESE ENCODER MODEL
# ──────────────────────────────────────────────
class L2Normalize(tf.keras.layers.Layer):
    """Serializable L2 normalization — replaces Lambda to avoid Keras safe_mode issues."""
    def call(self, x):
        return tf.math.l2_normalize(x, axis=1)

    def get_config(self):
        return super().get_config()


def build_encoder(vectorizer: layers.TextVectorization) -> Model:
    inp = tf.keras.Input(shape=(1,), dtype=tf.string)
    x = vectorizer(inp)
    x = layers.Embedding(input_dim=MAX_TOKENS, output_dim=EMBED_DIM, mask_zero=True)(x)
    x = layers.GlobalAveragePooling1D()(x)
    x = layers.Dense(64, activation="relu")(x)
    x = layers.Dense(EMBED_DIM)(x)
    x = L2Normalize()(x)  # serializable, no Lambda
    return Model(inp, x, name="encoder")


# ──────────────────────────────────────────────
# 5. CONTRASTIVE LOSS
# ──────────────────────────────────────────────
def contrastive_loss(y_true, embeddings_a, embeddings_b, margin: float = MARGIN):
    distances = tf.norm(embeddings_a - embeddings_b, axis=1)
    y_true = tf.cast(y_true, tf.float32)
    loss_pos = y_true * tf.square(distances)
    loss_neg = (1 - y_true) * tf.square(tf.maximum(margin - distances, 0))
    return tf.reduce_mean(loss_pos + loss_neg)


# ──────────────────────────────────────────────
# 6. TRAINING LOOP
# ──────────────────────────────────────────────
def train(encoder, anchors, comparisons, labels):
    n = len(labels)
    indices = list(range(n))
    random.shuffle(indices)
    split = int(n * TRAIN_SPLIT)
    train_idx, val_idx = indices[:split], indices[split:]

    def get_batch(idx_list, batch_size):
        for i in range(0, len(idx_list), batch_size):
            batch = idx_list[i:i+batch_size]
            a = np.array([anchors[j] for j in batch]).reshape(-1, 1)
            c = np.array([comparisons[j] for j in batch]).reshape(-1, 1)
            y = np.array([labels[j] for j in batch])
            yield a, c, y

    optimizer = tf.keras.optimizers.Adam(learning_rate=1e-3)
    history = {"train_loss": [], "val_loss": []}

    for epoch in range(EPOCHS):
        # --- Train ---
        train_losses = []
        for a, c, y in get_batch(train_idx, BATCH_SIZE):
            with tf.GradientTape() as tape:
                emb_a = encoder(a, training=True)
                emb_c = encoder(c, training=True)
                loss = contrastive_loss(y, emb_a, emb_c)
            grads = tape.gradient(loss, encoder.trainable_variables)
            optimizer.apply_gradients(zip(grads, encoder.trainable_variables))
            train_losses.append(float(loss))

        # --- Validate ---
        val_losses = []
        for a, c, y in get_batch(val_idx, BATCH_SIZE):
            emb_a = encoder(a, training=False)
            emb_c = encoder(c, training=False)
            val_losses.append(float(contrastive_loss(y, emb_a, emb_c)))

        t_loss = np.mean(train_losses)
        v_loss = np.mean(val_losses)
        history["train_loss"].append(t_loss)
        history["val_loss"].append(v_loss)

        if (epoch + 1) % 5 == 0:
            print(f"  Epoch {epoch+1:3d}/{EPOCHS} | train_loss={t_loss:.4f} | val_loss={v_loss:.4f}")

    return history


# ──────────────────────────────────────────────
# 7. PLOT LOSS CURVE
# ──────────────────────────────────────────────
def plot_history(history: dict):
    plt.figure(figsize=(8, 4))
    plt.plot(history["train_loss"], label="Train Loss")
    plt.plot(history["val_loss"],   label="Val Loss")
    plt.xlabel("Epoch")
    plt.ylabel("Contrastive Loss")
    plt.title("KarsaBahan — Training Curve")
    plt.legend()
    plt.tight_layout()
    out = "models/training_curve.png"
    plt.savefig(out)
    print(f"[plot] Saved to {out}")


# ──────────────────────────────────────────────
# MAIN
# ──────────────────────────────────────────────
if __name__ == "__main__":
    records = load_dataset(DATA_PATH)
    anchors, comparisons, labels = build_pairs(records)

    all_texts = anchors + comparisons
    vectorizer = build_vectorizer(all_texts)
    export_vocab(vectorizer, VOCAB_OUT)

    encoder = build_encoder(vectorizer)
    encoder.summary()

    print(f"\n[train] Starting {EPOCHS} epochs ...")
    history = train(encoder, anchors, comparisons, labels)
    plot_history(history)

    os.makedirs(os.path.dirname(MODEL_OUT), exist_ok=True)
    encoder.save(MODEL_OUT)
    print(f"\n[done] Model saved → {MODEL_OUT}")
    print("Next step: run export_tflite.py")
