import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Muat kredensial signing dari android/key.properties.
// File ini TIDAK boleh masuk git (sudah di-gitignore); lihat key.properties.example.
// Untuk CI, file yang sama direkonstruksi dari GitHub Actions secret
// (lihat .github/workflows/release.yml).
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        load(FileInputStream(keystorePropertiesFile))
    }
}

// Hanya build RELEASE yang wajib punya kredensial signing. Build debug
// (mis. job CI) tetap jalan tanpa key.properties.
val isReleaseBuild = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}

android {
    namespace = "id.ac.amikompurwokerto.amikom_student"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "id.ac.amikompurwokerto.amikom_student"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystoreProperties.size > 0) {
            create("release") {
                storeFile = rootProject.file(
                    keystoreProperties.getProperty("storeFile") ?: "release.jks"
                )
                storePassword =
                    keystoreProperties.getProperty("storePassword") ?: ""
                keyAlias = keystoreProperties.getProperty("keyAlias") ?: ""
                keyPassword =
                    keystoreProperties.getProperty("keyPassword") ?: ""
            }
        }
    }

    buildTypes {
        release {
            // GAGAL (fail-fast) jika key release tidak tersedia, sehingga tidak
            // ada kemungkinan APK debug-signed yang ter-publish sebagai rilis.
            val missingSigning = keystoreProperties.size == 0 ||
                keystoreProperties.getProperty("storePassword").isNullOrBlank()
            if (missingSigning) {
                if (isReleaseBuild) {
                    throw GradleException(
                        "Kredensial signing release belum lengkap. Salin " +
                            "android/key.properties.example menjadi android/key.properties " +
                            "dan isi nilainya. Untuk CI, set secret KEYSTORE_BASE64, " +
                            "KEYSTORE_PASSWORD, KEY_ALIAS, dan KEY_PASSWORD."
                    )
                }
            } else {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}
