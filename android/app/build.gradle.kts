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

    signingConfigs {
        create("config") {
            storeFile = file("../signing_file/BarcodeToSheet.jks") // Use double quotes here
            storePassword = "common@123" // Use double quotes here
            keyAlias = "BarcodeToSheet" // Use double quotes here
            keyPassword = "common@123" // Use double quotes here
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.vel.barcodetosheet"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = 63
        versionName = "6.3"
        signingConfig = signingConfigs.getByName("config") // Get the signing config by name
    }

    // BOC: Product flavors for testing Firebase security rules
    // PURPOSE: Allows building separate apps for production and test Firebase
    // BY: Claude Code on 28-12-2025
    //
    // Usage:
    //   flutter run --flavor production (uses android/app/src/production/google-services.json)
    //   flutter run --flavor testEnv (uses android/app/src/testEnv/google-services.json)
    //
    // Setup:
    //   1. Create android/app/src/production/ and android/app/src/testEnv/
    //   2. Put respective google-services.json in each folder
    //   3. Build with the desired flavor
    flavorDimensions += "environment"
    productFlavors {
        create("production") {
            dimension = "environment"
            // Uses production Firebase
            // google-services.json from android/app/src/production/
        }
        create("testEnv") {
            dimension = "environment"
            applicationIdSuffix = ".test"
            versionNameSuffix = "-test"
            // Uses test Firebase
            // google-services.json from android/app/src/testEnv/
        }
    }
    // EOC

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
