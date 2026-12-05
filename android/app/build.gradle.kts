import java.io.File
import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // AGP 9.0+ has built-in Kotlin compilation. The Flutter Gradle Plugin must be applied after the Android plugin.
    id("dev.flutter.flutter-gradle-plugin")
    // Firebase
    id("com.google.gms.google-services")
}

// Firebase dependencies are managed natively by Flutter plugins (firebase_core & firebase_analytics)
dependencies {
    // Required by 'flutter_local_notifications' (and 'background_downloader'):
    // Modern Android Gradle plugin requires core library desugaring to backport
    // Java 8+ APIs (such as java.time and streams) to older Android versions without runtime crashes.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    // Periodic background calendar sync (CalendarSyncWorker).
    implementation("androidx.work:work-runtime-ktx:2.10.0")
}

android {
    namespace = "com.rex9.atomicos" // $APPLICATION_ID
    // permission_handler_android requires API 37. Platform is installed
    // (or symlinked) as android-37.
    compileSdk = 37
    ndkVersion = "28.2.13676358"

    compileOptions {
        // Flag to enable Java 8+ API desugaring for flutter_local_notifications
        isCoreLibraryDesugaringEnabled = true

        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
    }

    // Resolve target environment from environment variables, project properties, or dart-defines
    val dartDefines = project.findProperty("dart-defines") as String?
    val targetEnvFromDefines = if (!dartDefines.isNullOrEmpty()) {
        dartDefines.split(",").mapNotNull {
            try {
                String(Base64.getDecoder().decode(it))
            } catch (_: Exception) {
                it
            }
        }.firstOrNull { it.startsWith("TARGET_ENV=") || it.startsWith("APP_ENV=") }?.substringAfter("=") ?: ""
    } else {
        ""
    }
    val targetEnv = System.getenv("TARGET_ENV") ?: project.findProperty("target_env") as String? ?: targetEnvFromDefines
    val isUat = targetEnv.contains("uat")

    defaultConfig {
        // Dynamically assigns package name, display name, and deep-link scheme for Prod vs UAT
        applicationId = if (isUat) "com.rex9.atomicos.uat" else "com.rex9.atomicos"
        manifestPlaceholders["appName"] = if (isUat) "AtomicOS UAT" else "AtomicOS"
        manifestPlaceholders["deepLinkScheme"] = if (isUat) "atomicos-uat" else "atomicos"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        testInstrumentationRunner = "pl.leancode.patrol.PatrolJUnitRunner"
    }

    val keystoreProps = Properties()
    val keyPropsFile = file("key.properties").takeIf { it.exists() } ?: file("../key.properties")
    if (keyPropsFile.exists()) {
        FileInputStream(keyPropsFile).use { keystoreProps.load(it) }
    }

    signingConfigs {
        create("release") {
            val configuredKeystore = file("../keystores/atomicos-upload-keystore.jks")
            val keystoreFile = if (configuredKeystore.exists()) {
                configuredKeystore
            } else {
                file("../keystores").listFiles()?.firstOrNull { it.name.endsWith("-upload-keystore.jks") && !it.name.contains(".example") } ?: configuredKeystore
            }
            val storePass = System.getenv("KEYSTORE_PASSWORD") ?: keystoreProps.getProperty("storePassword")
            val keyPass = System.getenv("KEY_PASSWORD") ?: keystoreProps.getProperty("keyPassword") ?: storePass
            val alias = System.getenv("KEY_ALIAS") ?: keystoreProps.getProperty("keyAlias") ?: "upload"

            if (keystoreFile.exists() && !storePass.isNullOrEmpty()) {
                storeFile = keystoreFile
                storePassword = storePass
                keyAlias = alias
                keyPassword = keyPass
            }
        }
    }

    buildTypes {
        release {
            val releaseConfig = signingConfigs.getByName("release")
            val isReleaseTask = gradle.startParameter.taskNames.any { task ->
                task.contains("Release", ignoreCase = true)
            }

            if (releaseConfig.storeFile?.exists() == true && !releaseConfig.storePassword.isNullOrEmpty()) {
                signingConfig = releaseConfig
            } else if (isReleaseTask) {
                throw GradleException("❌ Release signing failed: Keystore file or password missing. For UAT/Prod release builds, please configure android/key.properties or KEYSTORE_PASSWORD.")
            } else {
                // Safe fallback only during local debug execution (e.g. flutter run / assembleDebug)
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_21)
    }
}

flutter {
    source = "../.."
}
