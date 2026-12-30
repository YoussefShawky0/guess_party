import java.util.Properties
import java.io.FileInputStream
import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val isProductionReleaseTask = gradle.startParameter.taskNames.any {
    it.contains("Production", ignoreCase = true) &&
        it.contains("Release", ignoreCase = true)
}

android {
    namespace = "com.youssefshawky.guessparty"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
        }
    }

    defaultConfig {
        applicationId = "com.youssefshawky.guessparty"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Google's public sample ID also satisfies the manifest for ad-free releases.
    val testAdMobAppId = "ca-app-pub-3940256099942544~3347511713"
    val productionAdMobAppId = providers.environmentVariable("GUESS_PARTY_ADMOB_APP_ID")
        .orNull?.takeIf { it.isNotBlank() }
        ?: keystoreProperties.getProperty("admobAppId")?.takeIf { it.isNotBlank() }
    val noAds = providers.environmentVariable("GUESS_PARTY_NO_ADS")
        .orElse(providers.gradleProperty("GUESS_PARTY_NO_ADS")).orNull == "true"

    fun validateProductionAds() {
        if (noAds && productionAdMobAppId != null) {
            throw GradleException("GUESS_PARTY_NO_ADS=true conflicts with a configured admobAppId.")
        }
        if (!noAds && productionAdMobAppId == null) {
            throw GradleException("admobAppId is not set in key.properties.")
        }
        if (noAds) {
            val hasAdUnits = providers.gradleProperty("dart-defines").orNull.orEmpty()
                .split(",").filter { it.isNotEmpty() }.any {
                    val define = String(Base64.getDecoder().decode(it), Charsets.UTF_8)
                    val key = define.substringBefore("=")
                    (key == "ADMOB_INTERSTITIAL_ID" || key == "ADMOB_REWARDED_ID") &&
                        define.substringAfter("=", "").isNotBlank()
                }
            if (hasAdUnits) {
                throw GradleException("GUESS_PARTY_NO_ADS=true conflicts with configured AdMob ad units.")
            }
        }
    }

    if (isProductionReleaseTask) {
        validateProductionAds()
    } else {
        // Aggregate tasks such as assemble can also include the production release.
        gradle.taskGraph.whenReady {
            if (hasTask(":app:processProductionReleaseMainManifest")) {
                validateProductionAds()
            }
        }
    }

    flavorDimensions += "environment"
    productFlavors {
        create("development") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "Guess Party Dev")
            manifestPlaceholders["admobAppId"] = testAdMobAppId
        }
        create("staging") {
            dimension = "environment"
            applicationIdSuffix = ".staging"
            versionNameSuffix = "-staging"
            resValue("string", "app_name", "Guess Party Staging")
            manifestPlaceholders["admobAppId"] = testAdMobAppId
        }
        create("production") {
            dimension = "environment"
            resValue("string", "app_name", "Guess Party")
            manifestPlaceholders["admobAppId"] = productionAdMobAppId ?: testAdMobAppId
        }
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            if (isProductionReleaseTask && !keystorePropertiesFile.exists()) {
                throw GradleException("Production release signing is not configured.")
            }
            // Release artifacts are never signed with the debug key. A production
            // key.properties file is supplied outside version control/through CI.
            if (keystorePropertiesFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}
