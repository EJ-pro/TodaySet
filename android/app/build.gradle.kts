import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Upload key for Play. android/key.properties is git-ignored; see
// docs/02 Dev/출시 빌드와 서명.md and android/key.properties.example.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) FileInputStream(keystorePropertiesFile).use { load(it) }
}
val hasReleaseKey = keystorePropertiesFile.exists()

// Kakao native app key for the Kakao login redirect scheme in AndroidManifest
// (kakao<key>://oauth). Not secret, but kept out of git with the other keys:
// add `kakao.nativeAppKey=...` to android/local.properties.
val localProperties = Properties().apply {
    val f = rootProject.file("local.properties")
    if (f.exists()) FileInputStream(f).use { load(it) }
}
val kakaoNativeAppKey: String = localProperties.getProperty("kakao.nativeAppKey") ?: ""

// AdMob app id (AndroidManifest meta-data). Google's sample id until the real
// one is in android/local.properties as admob.appId. Ad *unit* ids come from
// .env.json; debug builds always use Google's demo units.
val admobAppId: String = localProperties.getProperty("admob.appId")
    ?: "ca-app-pub-3940256099942544~3347511713"

android {
    namespace = "com.ejpro.todayset"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Permanent: the Play listing is tied to this id.
        applicationId = "com.ejpro.todayset"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["kakaoNativeAppKey"] = kakaoNativeAppKey
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to the debug key: a debug-signed bundle can't go to Play.
            if (hasReleaseKey) signingConfig = signingConfigs.getByName("release")
            // R8 keep rules for classes made by reflection (WorkManager, billing, Kakao).
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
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

// Stop release builds early with instructions instead of producing an unsigned build.
gradle.taskGraph.whenReady {
    val releaseTask = allTasks.any { it.project == project && it.name.contains("Release") }
    if (releaseTask && !hasReleaseKey) {
        throw GradleException(
            "android/key.properties is missing, so the release build can't be signed. " +
                "See docs/02 Dev/출시 빌드와 서명.md (copy android/key.properties.example)."
        )
    }
}
