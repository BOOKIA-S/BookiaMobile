import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Screen 13: android/app/google-services.json comes from the Firebase console
// and is not in Git (COD-06). Without it push stays off and the app builds.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Screen 08: Google Maps key from android/local.properties (MAPS_API_KEY),
// which is not in Git, or from the MAPS_API_KEY environment variable (CI
// secret). Without it the map stays grey; nothing else breaks.
val mapsApiKey: String =
    Properties()
        .apply {
            val file = rootProject.file("local.properties")
            if (file.exists()) file.inputStream().use { load(it) }
        }
        .getProperty("MAPS_API_KEY")
        ?: System.getenv("MAPS_API_KEY")
        ?: ""

android {
    namespace = "mx.bookia.bookia_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "mx.bookia.bookia_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // TEC-03: Android API 24 minimum (docs/CONSTITUTION.md 2.1).
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["MAPS_API_KEY"] = mapsApiKey
    }

    // Release key comes from CI secrets (.github/workflows/release.yml); never
    // from the repo (COD-06). Without it, local release builds use the debug
    // key, but the release workflow (BOOKIA_REQUIRE_RELEASE_KEY) stops instead.
    val releaseKeystore = System.getenv("ANDROID_KEYSTORE_PATH")
    if (releaseKeystore == null && System.getenv("BOOKIA_REQUIRE_RELEASE_KEY") == "true") {
        throw GradleException("ANDROID_KEYSTORE_PATH is required to build a published release")
    }
    signingConfigs {
        if (releaseKeystore != null) {
            create("release") {
                storeFile = file(releaseKeystore)
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(
                if (releaseKeystore != null) "release" else "debug",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
