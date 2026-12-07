plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.example.aplikasi_akuntansi_angkringan"

    // AndroidX terbaru membutuhkan compileSdk minimal 36.
    compileSdk = 36

    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.example.aplikasi_akuntansi_angkringan"

        minSdk = flutter.minSdkVersion

        // Tidak perlu dipaksa menjadi 36 untuk memperbaiki error ini.
        // compileSdk dan targetSdk merupakan konfigurasi yang berbeda.
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Masih boleh digunakan untuk APK pengujian skripsi.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}