import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// `flutter build appbundle --dart-define=STORE=play` Play sürümünü derler.
// Bkz. lib/core/edition.dart
val isPlay = (project.findProperty("dart-defines") as String?).orEmpty()
    .split(",")
    .filter { it.isNotEmpty() }
    .any { String(Base64.getDecoder().decode(it)) == "STORE=play" }

// Sürüm anahtarı: android/key.properties (storeFile, storePassword) ya da
// KEYSTORE_PATH ve KEYSTORE_PASSWORD. Yoksa APK debug anahtarıyla imzalanır.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.reader().use { load(it) }
}
val keystorePath: String? = System.getenv("KEYSTORE_PATH") ?: keyProperties.getProperty("storeFile")
val keystorePassword: String? = System.getenv("KEYSTORE_PASSWORD") ?: keyProperties.getProperty("storePassword")
check(!isPlay || keystorePath != null) { "Play sürümü için sürüm anahtarı gerekli." }

android {
    namespace = "io.github.sumire4.eureka"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications eski Android sürümlerinde bunu gerektirir.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.sumire4.eureka"
        minSdk = flutter.minSdkVersion
        targetSdk = maxOf(36, flutter.targetSdkVersion)
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePath != null) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = keystorePassword
                keyAlias = keyProperties.getProperty("keyAlias") ?: "upload"
                keyPassword = keyProperties.getProperty("keyPassword") ?: keystorePassword
            }
        }
    }
    val releaseSigning = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")

    // Google'a şifreli bağımlılık listesi eklenmesin (F-Droid kabul etmez).
    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    if (isPlay) {
        sourceSets.getByName("release").manifest.srcFile("src/play/AndroidManifest.xml")
    }

    buildTypes {
        release {
            signingConfig = releaseSigning
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
