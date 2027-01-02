import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    id("com.google.firebase.firebase-perf")
}

// Version SSOT for Android and iOS: pubspec.yaml (`version: <name>+<build>`).
//
// `flutter.versionCode` in android/local.properties is only rewritten by the
// Flutter CLI, so it goes stale when the bundle is built from Android Studio
// and would silently ship an already-used versionCode to Play. Reading the
// manifest here keeps every entry point (CLI, Android Studio, fastlane) on the
// same version. For AAB the artifact also uses an override of
// `abiCode * 1000 + versionCode`, so only the plain versionCode reaches Play.
fun readPubspecVersion(): Pair<String, String> {
    val manifest = rootProject.file("../pubspec.yaml")
    check(manifest.exists()) { "Cannot read app version, missing manifest: $manifest" }
    val raw = manifest.readLines()
        .firstOrNull { it.trimStart().startsWith("version:") }
        ?.substringAfter("version:")
        ?.substringBefore("#")
        ?.trim()
        ?.removeSurrounding("\"")
        ?.removeSurrounding("'")
    val parts = raw.orEmpty().split("+").map { it.trim() }
    check(parts.size == 2) {
        "pubspec.yaml `version:` must be <name>+<code> (e.g. 1.0.0+2), found: $raw"
    }
    return parts[0] to parts[1]
}

val (pubspecVersionName, pubspecVersionCode) = readPubspecVersion()

val effectiveVersionCode = (project.findProperty("flutter-version-code") as String?)?.toIntOrNull()
    ?: (project.findProperty("flutterVersionCode") as String?)?.toIntOrNull()
    ?: pubspecVersionCode.toInt()

val effectiveVersionName = (project.findProperty("flutter-version-name") as String?)
    ?: (project.findProperty("flutterVersionName") as String?)
    ?: pubspecVersionName

// Only the PR compile job may explicitly opt out of release signing.
val hasCompileOnly = System.getenv("ANDROID_COMPILE_ONLY") == "true"
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (!hasCompileOnly && keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use(keystoreProperties::load)
}

android {
    namespace = "vn.sosachxin.finance"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
        // Required by flutter_local_notifications 10+ (scheduled/local
        // reminders) even on our minSdk 28 — the plugin's own Android code
        // needs the desugared JDK libs to compile. See coreLibraryDesugaring
        // dependency below; doesn't affect release build correctness, only
        // adds the desugared library at compile time.
        isCoreLibraryDesugaringEnabled = true
    }

    sourceSets {
        getByName("main").java.srcDirs("core/main/common")
    }

    defaultConfig {
        applicationId = "vn.sosachxin.finance"
        minSdk = 28
        targetSdk = 37
        versionCode = effectiveVersionCode
        versionName = effectiveVersionName
        // Enabling multidex support.
        multiDexEnabled = true
    }

    // Extract native libraries at install time for Android loaders that cannot
    // reliably load Flutter directly from an uncompressed APK entry.
    packaging {
        jniLibs.useLegacyPackaging = true
    }

    buildFeatures {
        buildConfig = true
    }

    signingConfigs {
        if (!hasCompileOnly) {
            create("release") {
                val requiredKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
                check(requiredKeys.all { !keystoreProperties.getProperty(it).isNullOrBlank() }) {
                    "Release signing requires complete key.properties; only PR compile may use ANDROID_COMPILE_ONLY=true"
                }
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                check(storeFile!!.isFile) { "Release keystore file is missing" }
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        getByName("release") {
            // Compile-only output is unsigned and must never reach a store lane.
            signingConfig = if (hasCompileOnly) null else signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    flavorDimensions += "environment"
    productFlavors {
        create("prod") {
            dimension = "environment"
        }
    }

    lint {
        checkReleaseBuilds = false
    }
}

// Play-generated APKs need the same extraction policy as locally built APKs.
androidComponents {
    onVariants(selector().all()) { variant ->
        variant.packaging.jniLibs.useLegacyPackagingFromBundle.set(true)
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

dependencies {
    implementation("androidx.constraintlayout:constraintlayout:2.2.1")
    implementation("com.airbnb.android:lottie:6.7.1")
    implementation(platform("com.google.firebase:firebase-bom:35.1.0"))
    implementation("com.google.firebase:firebase-analytics")
    implementation("com.google.firebase:firebase-crashlytics")
    implementation("com.google.firebase:firebase-appcheck-playintegrity")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
