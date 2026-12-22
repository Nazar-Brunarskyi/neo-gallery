plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
}

// Values a build takes from the environment; an empty variable counts as unset. A release sets
// all three; a local build needs none, and then asks the emulator's host for the number.
fun fromEnvironment(name: String, default: String): String =
    providers.environmentVariable(name).orNull?.takeIf { it.isNotEmpty() } ?: default

val serverUrl = fromEnvironment("NEO_SERVER_URL", "http://10.0.2.2:8787")
val buildMoment = fromEnvironment("NEO_BUILD_MOMENT", "")
val versionCodeText = fromEnvironment("NEO_VERSION_CODE", "1")

// The release key (P-30): the keystore file, its password, the key's alias and the key's password.
// `just android keystore-create` makes the key; the workflow writes it into a temporary file. A
// debug build, the tests and lint need none of them; a release build stops without them.
val releaseSigningNames = listOf(
    "NEO_ANDROID_KEYSTORE_FILE",
    "NEO_ANDROID_KEYSTORE_PASSWORD",
    "NEO_ANDROID_KEY_ALIAS",
    "NEO_ANDROID_KEY_PASSWORD",
)
val releaseSigning = releaseSigningNames.associateWith { fromEnvironment(it, "") }
val missingReleaseSigning = releaseSigningNames.filter { releaseSigning.getValue(it).isEmpty() }

// A value as a Java string literal in BuildConfig.
fun javaString(value: String): String =
    "\"" + value.replace("\\", "\\\\").replace("\"", "\\\"") + "\""

android {
    namespace = "com.neogallery.app"
    // Android 17 with its second minor release (37.2): the Compose libraries need 37.1 or later.
    compileSdk {
        version = release(37) {
            minorApiLevel = 2
        }
    }

    defaultConfig {
        applicationId = "com.neogallery.app"
        minSdk = 26
        targetSdk = 37
        versionCode = versionCodeText.toIntOrNull()
            ?: error("NEO_VERSION_CODE must be a whole number, got '$versionCodeText'.")
        versionName = buildMoment.ifEmpty { "dev" }
        ndk {
            abiFilters += listOf("arm64-v8a", "x86_64")
        }
        buildConfigField("String", "SERVER_URL", javaString(serverUrl))
        buildConfigField("String", "BUILD_MOMENT", javaString(buildMoment))
    }

    signingConfigs {
        if (missingReleaseSigning.isEmpty()) {
            create("release") {
                storeFile = file(releaseSigning.getValue("NEO_ANDROID_KEYSTORE_FILE"))
                storeType = "PKCS12"
                storePassword = releaseSigning.getValue("NEO_ANDROID_KEYSTORE_PASSWORD")
                keyAlias = releaseSigning.getValue("NEO_ANDROID_KEY_ALIAS")
                keyPassword = releaseSigning.getValue("NEO_ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
        }
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    testOptions {
        unitTests.all { it.useJUnitPlatform() }
    }

    lint {
        warningsAsErrors = true
        // These checks only say that a newer Gradle plugin, library or target SDK has come out. Their
        // answer changes with the outside world, not with this code, so as errors they would fail a
        // build of an unchanged commit. Versions are raised on purpose, in a change of their own.
        disable += setOf(
            "AndroidGradlePluginVersion",
            "GradleDependency",
            "NewerVersionAvailable",
            "OldTargetApi",
        )
    }
}

kotlin {
    compilerOptions {
        allWarningsAsErrors.set(true)
    }
}

// Without the release key, Gradle would make an unsigned release APK or bundle. The build stops
// instead, as soon as the tasks are planned and before any runs, when they include packaging either.
gradle.taskGraph.whenReady {
    val packagesRelease = listOf("packageRelease", "bundleRelease").any { hasTask("${project.path}:$it") }
    if (missingReleaseSigning.isNotEmpty() && packagesRelease) {
        throw GradleException(
            "A release build is signed with NeO Gallery's release key, so it needs " +
                "${releaseSigningNames.joinToString(", ")}. Not set: " +
                "${missingReleaseSigning.joinToString(", ")}.",
        )
    }
}

dependencies {
    implementation(project(":core-bindings"))
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.material3)
    implementation(libs.activity.compose)
    implementation(libs.lifecycle.viewmodel.compose)
    implementation(libs.lifecycle.runtime.compose)
    implementation(libs.kotlinx.coroutines.android)

    testImplementation(platform(libs.junit.bom))
    testImplementation(libs.junit.jupiter)
    testImplementation(libs.kotlinx.coroutines.test)
    testRuntimeOnly(libs.junit.platform.launcher)
}
