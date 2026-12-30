import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(keystorePropertiesFile.inputStream())
}

android {
    namespace = "com.simsek.datex"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "11"
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    defaultConfig {
        applicationId = "com.simsek.datex"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true

        // Deneme sürümü ayrı bir uygulama olarak kurulur; Play'deki sürümün ve verilerinin yanına gelir.
        val trial = System.getenv("DENEME") == "1"
        if (trial) {
            applicationIdSuffix = ".deneme"
            versionNameSuffix = "-deneme"
        }
        manifestPlaceholders["appLabel"] = if (trial) "Ajanda Deneme" else "DartexAjanda"

        // AdMob uygulama kimliği: derleme sırasında ADMOB_APP_ID verilmezse Google'ın deneme kimliği kullanılır
        // (reklamlar zaten kapalı kalır; gerçek kimlik verilince açılır).
        manifestPlaceholders["admobAppId"] =
            System.getenv("ADMOB_APP_ID")?.takeIf { it.isNotBlank() }
                ?: "ca-app-pub-3940256099942544~3347511713"
    }

    buildTypes {
        getByName("release") {
            // key.properties yoksa (yerel deneme) debug anahtarı; Play'e yalnızca release anahtarıyla imzalı AAB yüklenir.
            signingConfig = if (keystorePropertiesFile.exists())
                signingConfigs.getByName("release")
            else
                signingConfigs.getByName("debug")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.3")
    implementation("androidx.core:core:1.13.1")
    implementation("com.google.android.gms:play-services-location:21.3.0")
}

configurations.all {
    resolutionStrategy {
        force("androidx.annotation:annotation-experimental:1.4.1")
    }
}
