plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "earth.nanjil.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "earth.nanjil.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The owner's key comes from the build machine's settings, never from this repository.
    val ownKey = System.getenv("ANDROID_KEYSTORE_FILE")
    signingConfigs {
        if (!ownKey.isNullOrEmpty()) create("owner") {
            storeFile = file(ownKey)
            storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
            keyAlias = "naanjil"
            keyPassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (ownKey.isNullOrEmpty()) "debug" else "owner")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("androidx.core:core:1.13.1")
    implementation("androidx.work:work-runtime:2.10.0")
}

flutter {
    source = "../.."
}
