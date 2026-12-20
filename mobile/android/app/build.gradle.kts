import java.net.URI
import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseStore = System.getenv("EDUPO_KEYSTORE")
val releaseAppId = System.getenv("EDUPO_APPLICATION_ID") ?: "fr.edupo.mobile"

android {
    namespace = "com.example.mobile"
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
        applicationId = releaseAppId
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!releaseStore.isNullOrBlank()) {
            create("distribution") {
                storeFile = file(releaseStore)
                storePassword = System.getenv("EDUPO_STORE_PASSWORD")
                keyAlias = System.getenv("EDUPO_KEY_ALIAS")
                keyPassword = System.getenv("EDUPO_KEY_PASSWORD")
            }
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("distribution")
        }
    }
}

// Local validation builds may be unsigned. Never ship a debug signature or a local API.
val apiBase = providers.gradleProperty("dart-defines").orNull.orEmpty()
    .split(",").map { String(Base64.getDecoder().decode(it)) }
    .lastOrNull { it.startsWith("API_BASE_URL=") }?.substringAfter("=")
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        val url = apiBase?.let { URI(it) }
        require(url?.scheme == "https" && !url.host.isNullOrBlank() &&
            url.host !in setOf("localhost", "127.0.0.1", "[::1]", "10.0.2.2") &&
            url.rawQuery == null && url.rawFragment == null && url.userInfo == null) {
            "Définissez API_BASE_URL avec une URL HTTPS publique."
        }
    }
}

flutter {
    source = "../.."
}
