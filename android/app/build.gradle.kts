
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.shreynagda.guess_up"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.shreynagda.guess_up"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

base {
    archivesName.set("bujho-${flutter.versionName}-${flutter.versionCode}")
}

// Copy and rename the release AAB to the user home folder for build tracking.
tasks.register<Copy>("copyReleaseAabToUserFolder") {
    val userDir = file("${System.getProperty("user.home")}/guess_up_builds")
    val version = flutter.versionName
    val versionCode = flutter.versionCode
    val generatedAabName = "bujho-${version}-${versionCode}-release.aab"
    val finalAabName = "bujho-${version}-${versionCode}.aab"

    from(layout.buildDirectory.dir("outputs/bundle/release"))
    include(generatedAabName)
    into(userDir)
    rename(generatedAabName, finalAabName)

    doFirst {
        userDir.mkdirs()
    }
    doLast {
        println("Copied AAB to: ${userDir.absolutePath}/$finalAabName")
    }
}

// Ensure the copy runs after the release bundle is built.
tasks.matching { it.name == "bundleRelease" }.configureEach {
    finalizedBy("copyReleaseAabToUserFolder")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:33.13.0"))
}
