plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.vel.barcodetosheet"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    // BOC: Fix for GitHub Issue #18 - Move credentials to gradle.properties
    // PURPOSE: Avoid exposing signing credentials in source code
    // BY: Claude Code on 29-12-2025
    signingConfigs {
        create("config") {
            storeFile = file(project.findProperty("SIGNING_STORE_FILE") ?: "../signing_file/BarcodeToSheet.jks")
            storePassword = project.findProperty("SIGNING_STORE_PASSWORD")?.toString() ?: ""
            keyAlias = project.findProperty("SIGNING_KEY_ALIAS")?.toString() ?: ""
            keyPassword = project.findProperty("SIGNING_KEY_PASSWORD")?.toString() ?: ""
        }
    }
    // EOC: Fix for GitHub Issue #18

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.vel.barcodetosheet"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = 63
        versionName = "6.3"
        signingConfig = signingConfigs.getByName("config") // Get the signing config by name
    }

    buildTypes {
        release {
            // Configure the release build type if needed
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
