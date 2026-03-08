# KarsaBahan

> **Offline-first BOM (Bill of Materials) Consolidator** — Catat material per-proyek, merge antar proyek, AI bantu deduplikasi nama yang berbeda.

---

## Apa itu KarsaBahan?

KarsaBahan membantu engineer, mahasiswa, dan penghobi elektronik yang sering punya banyak proyek dengan daftar komponen yang tumpang-tindih. Masalah utama:

- "resistor 10k" di Proyek A = "Resistor 10K Ohm" di Proyek B → harusnya 1 baris
- Harus cek manual satu per satu saat mau beli bahan gabungan

**Solusi KarsaBahan:**
1. Buat proyek → tambah item bebas (tulis nama apapun)
2. AI cocokkan nama ke katalog referensi (275+ item)
3. Merge 2+ proyek → BOM terpadu, duplikat otomatis dijumlah

Tidak butuh internet. Semua proses berjalan di perangkat.

---

## Stack Teknologi (Current)

| Layer | Teknologi |
|-------|-----------|
| Mobile | **Flutter 3.41** (Dart 3.11) |
| UI | Material 3, Google Fonts (Inter), custom light theme |
| Database | **Drift** (SQLite, type-safe, reactive streams) |
| AI Matching | **TFLite** (Siamese network, cosine similarity) + **Jaro-Winkler** fallback |
| Tokenizer | Dart (port dari Python train pipeline) |
| Backup | JSON export/import via `share_plus` + `file_picker` |
| Target Android | API 26+ (Android 8), NDK 27, 16KB page alignment |

---

## Struktur Proyek

```
karsabahan/
├── README.md                    ← dokumen ini
├── START-TUTOR.md               ← panduan setup dari awal
├── CHANGELOG.md
│
├── ml/                          # Python ML pipeline (training + export)
│   ├── data/
│   │   └── karsabahan_training_data.csv   # dataset item referensi
│   ├── models/
│   │   ├── karsabahan_semantic.tflite     # model (0.16 MB)
│   │   └── vocab.json                     # kosakata 318 token
│   ├── scripts/
│   │   ├── train_model.py       # Siamese network + contrastive loss
│   │   ├── export_tflite.py     # Keras → TFLite (dynamic-range quant)
│   │   └── test_inference.py    # verifikasi 6 test case
│   ├── requirements.txt
│   └── README.md
│
└── karsabahan_flutter/          # Flutter Android app (PRIMARY)
    ├── lib/
    │   ├── main.dart            # bootstrap, theme, routing
    │   ├── data/
    │   │   ├── database.dart    # Drift schema v2 (Projects, MasterItems, ProjectItems)
    │   │   ├── database.g.dart  # generated (jangan diedit)
    │   │   └── seed_data.dart   # 275+ item referensi (Elektronika/Mekanik/Kimia)
    │   ├── services/
    │   │   ├── tokenizer.dart   # vocab lookup + domain prefix + padding
    │   │   ├── tflite_service.dart  # load model, inference, cosine similarity
    │   │   ├── jaro_winkler.dart    # string similarity fallback (threshold 0.75)
    │   │   └── ai_resolver.dart     # orchestrator: cache → TFLite → JW
    │   ├── screens/
    │   │   ├── project_list_screen.dart    # daftar proyek + buat baru
    │   │   ├── project_detail_screen.dart  # item dalam proyek + edit + hapus
    │   │   ├── add_item_screen.dart        # tambah item + AI resolve
    │   │   ├── consolidation_screen.dart   # merge N proyek → BOM terpadu
    │   │   └── settings_screen.dart        # backup, restore, clear data
    │   └── theme/
    │       └── app_theme.dart   # light theme (Slate palette)
    ├── assets/
    │   ├── karsabahan_semantic.tflite
    │   └── vocab.json
    ├── android/
    │   └── app/src/main/AndroidManifest.xml  # hasFragileUserData=true
    └── pubspec.yaml
```

---

## Fitur Utama

### 📂 Multi-Proyek
- Buat proyek tidak terbatas
- Tiap proyek punya daftar item sendiri

### ✏️ Tambah Item Bebas
- Tulis nama apapun (tidak harus ada di katalog)
- Item custom tetap bisa dikonsolidasi via nama (Jaro-Winkler)

### 🤖 AI Matching (Optional)
- Tap "Cari di Katalog AI" → model cocokkan ke 275+ item referensi
- Threshold: cosine ≥ 0.82 (TFLite) atau JW ≥ 0.75 (fallback)
- Jika cocok → linked ke `masterItemId` → key dedup saat merge

### 🔀 Konsolidasi BOM
1. Pilih 2+ proyek
2. AI merge: item dengan `masterItemId` sama → qty dijumlah
3. Custom item: JW ≥ 0.88 antar nama → dianggap sama
4. Hasil: BOM terpadu, baris unik, qty total per item

### 💾 Backup & Restore
- Export ke JSON (share ke Drive, WhatsApp, email, dll)
- Import dari JSON untuk restore
- `android:hasFragileUserData="true"` → Android tanya "Simpan data?" saat uninstall

---

## AI Model

- **Arsitektur:** Siamese network (shared weights), embedding dim=32
- **Training:** 50 epoch, contrastive loss, margin=0.8
- **Domain prefix:** `elec_` / `mek_` / `kim_` → cegah false positive lintas domain
- **Size:** 0.16 MB (dynamic-range quantized)
- **Katalog:** 275+ item seed (Elektronika ~130, Mekanik ~90, Kimia ~55)
- **Fallback:** Jaro-Winkler threshold 0.75 (aktif saat TFLite tidak tersedia)

### Hasil Test Inference

| Pair | Score | Hasil |
|------|-------|-------|
| `elec_esp32` ↔ `elec_esp32 devkit` | 0.9998 | ✓ sama |
| `elec_sensor dht22` ↔ `elec_dht22` | 0.9987 | ✓ sama |
| `elec_esp32` ↔ `mek_pipa pvc` | 0.46 | ✓ beda domain |
| `kim_resin uv` ↔ `mek_baut m3` | -0.006 | ✓ beda domain |

---

## Quick Start

Lihat **[START-TUTOR.md](./START-TUTOR.md)** untuk panduan lengkap step-by-step dari nol.

---

## Model Retraining

Ketika dataset perlu diperluas:

1. Edit `ml/data/karsabahan_training_data.csv` — tambah baris baru
2. Jalankan ulang pipeline ml (lihat `ml/README.md`)
3. Copy output ke `karsabahan_flutter/assets/`
4. Tambahkan item baru ke `seed_data.dart`
5. Bump `_kSeededKey` di `seed_data.dart` agar re-seed terjadi
6. Build APK baru

---

## License

MIT © 2026 KarsaBahan
