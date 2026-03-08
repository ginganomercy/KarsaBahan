# START-TUTOR — Panduan Setup KarsaBahan dari Nol

Dokumen ini ditujukan untuk siapa saja yang baru **clone repo ini** dan ingin menjalankan aplikasi dari awal — termasuk melatih ulang model AI-nya.

> **📌 Penting:** Beberapa folder **tidak di-upload ke GitHub** karena terlalu besar atau tidak perlu:
> - `ml/venv/` — virtual environment Python (dibuat lokal)
> - `karsabahan_flutter/.dart_tool/` — generated tool cache
> - `karsabahan_flutter/build/` — output build
> - `karsabahan_flutter/lib/data/database.g.dart` — **HARUS di-generate ulang lokal**

---

## Daftar Isi

1. [Prasyarat Global](#1-prasyarat-global)
2. [Clone Repo](#2-clone-repo)
3. [Setup ML Pipeline (Opsional — jika model belum ada)](#3-setup-ml-pipeline-opsional)
4. [Setup Flutter App](#4-setup-flutter-app)
5. [Jalankan ke Android](#5-jalankan-ke-android)
6. [Troubleshooting](#6-troubleshooting)
7. [Build Release APK](#7-build-release-apk)

---

## 1. Prasyarat Global

Install semua tool berikut **sebelum clone repo**:

### A. Flutter SDK

1. Download dari https://docs.flutter.dev/get-started/install/windows
2. Ekstrak ke folder pendek, contoh: `C:\flutter`
3. Tambahkan `C:\flutter\bin` ke `PATH` environment variable
4. Verifikasi:
   ```powershell
   flutter --version
   # Target: Flutter 3.22+ / Dart 3.3+
   ```

### B. Android Studio + SDK

1. Download Android Studio dari https://developer.android.com/studio
2. Saat install, centang:
   - Android SDK
   - Android SDK Platform-Tools
   - Android Virtual Device (opsional, jika mau pakai emulator)
3. Buka Android Studio → SDK Manager → Install:
   - **Android API 35** (target)
   - **Android API 26** (minimum)
   - **NDK 27.x** (wajib untuk TFLite)
4. Jalankan:
   ```powershell
   flutter doctor --android-licenses
   # Jawab 'y' untuk semua
   ```

### C. Java 17

Flutter dan Gradle membutuhkan **Java 17 spesifik** (bukan 21+):

1. Download JDK 17 LTS dari https://adoptium.net/
2. Set `JAVA_HOME`:
   ```powershell
   # Tambahkan ke System Environment Variables
   JAVA_HOME = C:\Program Files\Eclipse Adoptium\jdk-17.xxx
   ```
3. Verifikasi:
   ```powershell
   java -version
   # harus menampilkan: openjdk version "17.x.x"
   ```

### D. Python 3.10 atau 3.11 (hanya untuk ML)

> **Skip bagian ini jika model `.tflite` sudah ada di `karsabahan_flutter/assets/`**

Download dari https://www.python.org/downloads/

> ⚠️ Python 3.12+ **belum kompatibel** dengan TensorFlow 2.15. Gunakan 3.10 atau 3.11.

### E. Git

```powershell
git --version
# Jika belum ada: https://git-scm.com/download/win
```

---

## 2. Clone Repo

```powershell
# Ganti URL dengan URL repo aktual
git clone https://github.com/USERNAME/karsabahan.git

cd karsabahan

# Verifikasi struktur folder yang ada
ls
# Harus ada: README.md, START-TUTOR.md, ml/, karsabahan_flutter/
```

---

## 3. Setup ML Pipeline (Opsional)

> **Skip ke [Step 4](#4-setup-flutter-app)** jika file ini sudah ada:
> - `karsabahan_flutter/assets/karsabahan_semantic.tflite`
> - `karsabahan_flutter/assets/vocab.json`

### 3.1 Buat Virtual Environment

```powershell
cd ml

python -m venv venv

# Aktifkan (PowerShell)
.\venv\Scripts\Activate.ps1

# Jika muncul error "cannot be loaded because running scripts is disabled":
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
# Lalu coba lagi .\venv\Scripts\Activate.ps1
```

### 3.2 Install Dependencies

```powershell
# Pastikan venv sudah aktif — prompt akan menunjukkan (venv)
pip install -r requirements.txt

# Verifikasi TensorFlow terpasang
python -c "import tensorflow as tf; print(tf.__version__)"
# Harus: 2.15.x
```

### 3.3 Set Environment Variable (Windows — Wajib)

```powershell
# Agar karakter non-ASCII (nama-nama Bahasa Indonesia) tidak error
$env:PYTHONUTF8 = "1"

# Persistensi ke sesi PowerShell ini saja — ulangi setiap kali buka terminal baru
```

### 3.4 Train Model

```powershell
python scripts/train_model.py
```

Output yang diharapkan (sekitar 2–5 menit):
```
Epoch 50/50 - loss: 0.02 - val_loss: 0.03
✓ Saved: models/karsabahan_semantic.keras
✓ Saved: models/vocab.json (318 tokens)
✓ Saved: models/training_curve.png
```

### 3.5 Export ke TFLite

```powershell
python scripts/export_tflite.py
```

Output:
```
✓ Saved: models/karsabahan_semantic.tflite (0.16 MB)
```

### 3.6 Verifikasi

```powershell
python scripts/test_inference.py
```

Semua 6 test **harus PASS**:
```
[PASS] elec_esp32 ↔ elec_esp32 devkit v1: 0.9998
[PASS] elec_sensor dht22 ↔ elec_dht22: 0.9987
[PASS] elec_esp32 ↔ mek_pipa pvc: 0.46
...
All 6 tests PASSED
```

### 3.7 Salin Assets ke Flutter

```powershell
# Dari dalam folder ml/
copy models\karsabahan_semantic.tflite ..\karsabahan_flutter\assets\karsabahan_semantic.tflite
copy models\vocab.json ..\karsabahan_flutter\assets\vocab.json
```

---

## 4. Setup Flutter App

```powershell
cd karsabahan_flutter
```

### 4.1 Install Dart Packages

```powershell
flutter pub get
```

Output yang diharapkan:
```
Resolving dependencies...
Got dependencies.
```

### 4.2 Generate Database Code (WAJIB)

File `lib/data/database.g.dart` **tidak ada di repo** karena auto-generated. Harus dibuat lokal:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

Output yang diharapkan:
```
[INFO] Running build...
[INFO] Generated lib/data/database.g.dart
[INFO] Succeeded after X seconds
```

> ⚠️ **Jangan skip step ini.** Tanpa `database.g.dart`, app tidak akan bisa dikompilasi.

> ⚠️ Jalankan ulang perintah ini **setiap kali** `database.dart` dimodifikasi (perubahan schema, tambah method, dll).

### 4.3 Verifikasi Dependencies

```powershell
flutter doctor
```

Pastikan output menunjukkan:
```
[✓] Flutter
[✓] Android toolchain
[✓] Connected device
```

> Visual Studio tidak diperlukan — kita hanya build untuk Android.

---

## 5. Jalankan ke Android

### 5.1 Siapkan Perangkat Android

**Via USB (Disarankan):**
1. Aktifkan **Developer Options** di Android:
   - Settings → About Phone → ketuk "Build Number" 7 kali
2. Aktifkan **USB Debugging** di Developer Options
3. Hubungkan ke PC via USB
4. Saat muncul dialog di HP → pilih "Allow"

**Via Wireless (Android 11+):**
1. Developer Options → Wireless Debugging → aktifkan
2. Ikuti instruksi pairing via QR code atau PIN

### 5.2 Cek Device Terdeteksi

```powershell
flutter devices
# Contoh output:
# CPH2755 (mobile) • 33ec92b2 • android-arm64 • Android 14 (API 34)
```

### 5.3 Jalankan Aplikasi

```powershell
# Ganti <device-id> dengan ID dari flutter devices
flutter run -d <device-id>

# Contoh:
flutter run -d 33ec92b2

# PENTING: Saat PERTAMA kali setelah clone atau build bersih, gunakan:
flutter run -d <device-id> --no-hot
# Flag --no-hot memastikan schema database di-regenerate dengan benar
```

**Durasi build pertama kali:** 5–15 menit (Gradle download dependencies).
**Durasi build selanjutnya:** 30–60 detik.

Output sukses:
```
✓ Built build/app/outputs/flutter-apk/app-debug.apk
Installing app-debug.apk...
Syncing files to device...
```

---

## 6. Troubleshooting

### ❌ `database.g.dart: No such file or directory`

```powershell
dart run build_runner build --delete-conflicting-outputs
```

### ❌ `Namespace not specified` (saat Gradle build)

Edit `android/app/build.gradle.kts` dan pastikan ada:
```kotlin
android {
    namespace = "com.karsabahan"
    ...
}
```

### ❌ `flutter pub get` gagal / version conflict

```powershell
flutter pub cache clean
flutter pub get
```

### ❌ TFLite tidak bisa load model

Pastikan file ada:
```powershell
ls karsabahan_flutter\assets\
# Harus ada: karsabahan_semantic.tflite, vocab.json
```

Dan pastikan `pubspec.yaml` mendaftarkan assets:
```yaml
flutter:
  assets:
    - assets/karsabahan_semantic.tflite
    - assets/vocab.json
```

### ❌ Python `UnicodeDecodeError` saat training

```powershell
# Wajib set sebelum jalankan script Python
$env:PYTHONUTF8 = "1"
python scripts/train_model.py
```

### ❌ `venv\Scripts\Activate.ps1 cannot be loaded`

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### ❌ Build gagal dengan `NDK not found`

1. Buka Android Studio → SDK Manager → SDK Tools
2. Install **NDK (Side by side)** versi 27.x
3. Verifikasi di `local.properties`:
   ```
   ndk.dir=C\:\\Users\\USERNAME\\AppData\\Local\\Android\\Sdk\\ndk\\27.x.x
   ```

### ❌ Gradle build timeout (melebihi 30 menit)

Ini biasanya karena Gradle download plugin pertama kali. Biarkan sampai selesai. Jika benar-benar stuck:
```powershell
# Bersihkan Gradle cache
flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d <device-id> --no-hot
```

### ❌ `ClassNotFoundException: com.karsabahan.MainActivity`

```powershell
# Hapus APK lama dari HP terlebih dahulu (uninstall manual)
# Lalu:
flutter clean
flutter run -d <device-id> --no-hot
```

---

## 7. Build Release APK

Untuk distribusi (di luar Play Store):

### 7.1 Buat Keystore (Sekali Saja)

```powershell
keytool -genkey -v `
  -keystore karsabahan-release.jks `
  -alias karsabahan `
  -keyalg RSA -keysize 2048 `
  -validity 10000
```

> ⚠️ **Simpan file `.jks` ini dengan aman.** Jangan commit ke Git. Jika hilang, tidak bisa update app yang sudah terinstall.

### 7.2 Konfigurasi Signing

Buat file `android/key.properties` (jangan commit ke Git — sudah ada di `.gitignore`):
```properties
storePassword=<password-keystore>
keyPassword=<password-key>
keyAlias=karsabahan
storeFile=../karsabahan-release.jks
```

### 7.3 Build

```powershell
# APK langsung install
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk

# AAB untuk Play Store
flutter build appbundle --release
```

---

## Referensi Cepat

| Perintah | Fungsi |
|----------|--------|
| `flutter pub get` | Install semua Dart package |
| `dart run build_runner build --delete-conflicting-outputs` | Generate `database.g.dart` |
| `flutter devices` | Lihat daftar device tersambung |
| `flutter run -d <id>` | Jalankan app ke device |
| `flutter run -d <id> --no-hot` | Jalankan tanpa hot reload (pakai ini setelah clone atau perubahan schema) |
| `flutter clean` | Bersihkan cache build |
| `flutter build apk --release` | Build APK siap distribusi |

---

*Last updated: Maret 2026 — Stack: Flutter 3.41 / Dart 3.11 / Drift 2.18 / TFLite 0.12.1*
