plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.dhruva.focusguard"
    // Required by androidx.core 1.18 (pulled in by firebase_messaging).
    compileSdk = 36
    // Pinned above Flutter's default (flutter.ndkVersion) because sensors_plus
    // requires 27.0.12077973; NDK is backward compatible so this covers both.
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.dhruva.focusguard"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // firebase_messaging requires API 23 (Android 6.0).
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // dev/prod build flavors so a dev build can be installed side-by-side with a
    // prod build on the same device (distinct application ID + app name), and so
    // future phases can gate behavior on which flavor is running via Environment
    // (lib/app/config/environment.dart) — independent of debug vs. release mode
    // (kDebugMode), which is a separate axis.
    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            resValue(type = "string", name = "app_name", value = "FocusGuard Dev")
        }
        create("prod") {
            dimension = "environment"
            resValue(type = "string", name = "app_name", value = "FocusGuard")
        }
    }
}

flutter {
    source = "../.."
}
