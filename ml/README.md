# ml/ — KarsaBahan AI Training Pipeline

Pipeline Python untuk melatih Siamese neural network yang digunakan oleh aplikasi Flutter KarsaBahan untuk semantic matching material.

---

## Prasyarat

- **Python 3.10 atau 3.11** (TensorFlow 2.15 belum support Python 3.12+)
- pip
- Windows/Linux/macOS

---

## Setup Environment

```powershell
# Di dalam folder ml/
cd ml

# Buat virtual environment
python -m venv venv

# Aktifkan (Windows PowerShell)
.\venv\Scripts\Activate.ps1

# Aktifkan (Windows CMD)
venv\Scripts\activate.bat

# Aktifkan (Linux/macOS)
source venv/bin/activate

# Install dependencies (pinned versions — jangan ubah sembarangan)
pip install -r requirements.txt

# Wajib di Windows agar karakter non-ASCII tidak error
$env:PYTHONUTF8 = "1"   # PowerShell
# atau: set PYTHONUTF8=1  # CMD
```

---

## Urutan Eksekusi

### Step 1 — Train Model

```bash
python scripts/train_model.py
```

**Output:**
```
models/karsabahan_semantic.keras   # model Keras
models/vocab.json                  # kosakata 318 token
models/training_curve.png          # grafik loss per epoch
```

Durasi: ±2–5 menit (CPU).

### Step 2 — Export ke TFLite

```bash
python scripts/export_tflite.py
```

**Output:**
```
models/karsabahan_semantic.tflite  # < 0.2 MB (dynamic-range quantized)
```

### Step 3 — Verifikasi

```bash
python scripts/test_inference.py
```

Semua **6 test case harus PASS**:
- Pasangan sama domain → score tinggi (≥ 0.95)
- Pasangan beda domain → score rendah (< 0.5)

### Step 4 — Salin ke Flutter App

```powershell
# Dari folder root karsabahan/
copy ml\models\karsabahan_semantic.tflite karsabahan_flutter\assets\karsabahan_semantic.tflite
copy ml\models\vocab.json karsabahan_flutter\assets\vocab.json
```

---

## Detail Arsitektur Model

| Parameter | Nilai |
|-----------|-------|
| Tipe | Siamese network (shared-weight embedding) |
| Embedding dim | 32 |
| Sequence length | 16 token |
| Loss | Contrastive loss, margin=0.8 |
| Epochs | 50 |
| Quantization | Dynamic-range (float32 I/O, int8 weights) |
| Size | ~0.16 MB |

**Domain prefix** yang di-inject sebelum tokenisasi:
- `elec_` → Elektronika
- `mek_` → Mekanik
- `kim_` → Kimia

Prefix ini mencegah false positive lintas domain (misalnya "resin" Kimia ≠ "resin" di nama brand elektronik).

---

## Format Dataset

File: `data/karsabahan_training_data.csv`

```csv
canonical_name,domain,unit,aliases
"ESP32 DevKit V1",Elektronika,pcs,"ESP32,ESP-32,ESP32 Dev"
"Baut M3 x 10mm",Mekanik,pcs,"baut M3 10,M3x10,screw M3"
"Natrium Klorida NaCl",Kimia,kg,"NaCl,garam dapur teknis,sodium chloride"
```

| Kolom | Deskripsi |
|-------|-----------|
| `canonical_name` | Nama resmi tunggal (dipakai saat merge) |
| `domain` | `Elektronika`, `Mekanik`, atau `Kimia` |
| `unit` | Satuan default: `pcs`, `m`, `gram`, `liter`, `kg`, dll |
| `aliases` | Nama-nama alternatif untuk training contrastive pairs |

---

## Retraining (Menambah Item Baru)

1. Buka `data/karsabahan_training_data.csv`
2. Tambahkan baris baru mengikuti format di atas
3. Jalankan ulang Step 1 → 2 → 3 → 4
4. Di `karsabahan_flutter/lib/data/seed_data.dart`:
   - Tambahkan item baru ke array `_allItems`
   - Bump nilai `_kSeededKey` (contoh: `catalog_seeded_v5`)
5. Build ulang APK

> **Catatan:** APK baru diperlukan agar model baru tersampaikan ke perangkat. Tidak bisa update model secara OTA tanpa infrastruktur update.

---

## File yang Diabaikan Git

```
venv/                   # virtual environment Python
models/*.keras          # Keras checkpoint (bukan untuk produksi)
models/training_curve.png
__pycache__/
*.pyc
```

File yang **tetap di-commit**:
- `models/karsabahan_semantic.tflite` ← model produksi
- `models/vocab.json` ← diperlukan Flutter app
- `data/karsabahan_training_data.csv`
- `requirements.txt`
