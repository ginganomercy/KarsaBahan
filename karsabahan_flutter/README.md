# karsabahan_flutter

Flutter Android application untuk KarsaBahan — Offline BOM Consolidator dengan AI matching.

---

## Requirements

| Tool | Versi Minimum |
|------|---------------|
| Flutter | 3.22.0+ |
| Dart | 3.3.0+ |
| Android SDK | API 26 (Android 8.0) |
| NDK | 27.x |
| Java | 17 |

---

## Setup

```powershell
# Install Flutter dependencies
flutter pub get

# Generate Drift database code (WAJIB setelah clone / schema berubah)
dart run build_runner build --delete-conflicting-outputs

# Jalankan ke perangkat (pastikan device terhubung via USB dengan USB Debugging aktif)
flutter run -d <device-id>

# Cek device ID
flutter devices
```

---

## Struktur `lib/`

```
lib/
├── main.dart                 # Entry point: bootstrap TFLite, seed DB, jalankan app
│
├── data/
│   ├── database.dart         # Drift schema: Projects, MasterItems, ProjectItems
│   ├── database.g.dart       # AUTO-GENERATED — jangan diedit manual
│   └── seed_data.dart        # 275+ item katalog referensi
│
├── services/
│   ├── tokenizer.dart        # Vocab lookup, domain prefix, padding ke SEQ_LEN=16
│   ├── tflite_service.dart   # Load .tflite, jalankan inference, cosine similarity
│   ├── jaro_winkler.dart     # String similarity fallback (threshold 0.75)
│   └── ai_resolver.dart      # Orchestrator: cache → TFLite (≥0.82) → JW (≥0.75)
│
├── screens/
│   ├── project_list_screen.dart     # Home: daftar proyek, buat proyek baru
│   ├── project_detail_screen.dart   # Item dalam proyek, edit nama/qty, hapus
│   ├── add_item_screen.dart         # Tambah item + opsional AI resolve
│   ├── consolidation_screen.dart    # Merge N proyek → BOM terpadu
│   └── settings_screen.dart         # Export/Import JSON, hapus semua data
│
└── theme/
    └── app_theme.dart        # Light theme — Slate palette (SaaS-style)
```

---

## Database Schema (Drift v2)

### `projects`
| Kolom | Tipe | Keterangan |
|-------|------|------------|
| `id` | INTEGER PK | Auto-increment |
| `name` | TEXT | Nama proyek |
| `description` | TEXT | Deskripsi (opsional) |
| `created_at` | DATETIME | Waktu buat |

### `master_items` (katalog referensi AI)
| Kolom | Tipe | Keterangan |
|-------|------|------------|
| `id` | INTEGER PK | Auto-increment |
| `domain` | TEXT | `Elektronika` / `Mekanik` / `Kimia` / `Personal` |
| `canonical_name` | TEXT | Nama resmi untuk dedup |
| `unit` | TEXT | Satuan default |
| `aliases_json` | TEXT | JSON array alias |
| `embedding_json` | TEXT? | TFLite embedding (cached) |

### `project_items`
| Kolom | Tipe | Keterangan |
|-------|------|------------|
| `id` | INTEGER PK | Auto-increment |
| `project_id` | INTEGER FK | Referensi ke `projects` |
| `raw_name` | TEXT | Nama persis yang diketik user |
| `master_item_id` | INTEGER? | **NULL = custom item**; non-null = matched ke katalog |
| `unit` | TEXT | Satuan |
| `quantity` | REAL | Jumlah (integer dari UI) |
| `note` | TEXT | Catatan opsional |

> **Schema version:** 2. Dikelola oleh Drift `MigrationStrategy`.

---

## AI Matching Flow

```
User ketik nama
      ↓
[Cache in-memory] — sudah pernah di-resolve? → langsung return
      ↓
[TFLite Cosine] — score ≥ 0.82? → match (linked ke masterItemId)
      ↓
[Jaro-Winkler] — score ≥ 0.75? → match (linked ke masterItemId)
      ↓
Tidak cocok → item custom (masterItemId = null)
```

---

## Konsolidasi BOM

Saat user merge N proyek:

1. **Catalog match (`masterItemId` sama)** → qty dijumlah
2. **Custom item (JW antar rawName ≥ 0.88)** → dianggap sama → qty dijumlah
3. **Sisanya** → baris terpisah

---

## Backup & Data Safety

- `export_json` → file `KarsaBahan_backup_YYYYMMDD.json` di-share via Android share sheet
- `import_json` → restore dari file backup (proyek + item ditambahkan, tidak menimpa existing)
- `android:hasFragileUserData="true"` → Android 10+ menampilkan dialog "Simpan data app?" saat uninstall

---

## Build Release

```powershell
# Buat keystore (sekali saja, simpan aman)
keytool -genkey -v -keystore karsabahan-release.jks -alias karsabahan -keyalg RSA -keysize 2048 -validity 10000

# Build AAB (upload ke Play Store)
flutter build appbundle --release

# Build APK langsung install
flutter build apk --release
```

Konfigurasi signing di `android/app/build.gradle.kts` (jangan commit keystore ke Git).
