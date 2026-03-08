plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.karsabahan.karsabahan"  // must match MainActivity.kt package
    compileSdk = 36
    // NDK 27 — supports Android 16 (API 36) 16KB page alignment
    ndkVersion = "27.1.12297006"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.karsabahan"
        minSdk = 26  // tflite_flutter requires API 26+ for native TFLite runtime
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Android 16 mandatory: 16KB memory page alignment
        externalNativeBuild {
            cmake {
                cppFlags += "-Wl,-z,max-page-size=16384"
                arguments += "-DANDROID_STL=c++_shared"
            }
        }
    }

    packaging {
        jniLibs {
            // Required for Android 16: page-aligned .so loading
            useLegacyPackaging = false
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
