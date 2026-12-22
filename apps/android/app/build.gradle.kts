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

    buildFeatures {
        compose = true
        buildConfig = true
    }

    testOptions {
        unitTests.all { it.useJUnitPlatform() }
    }

    lint {
        warningsAsErrors = true
    }
}

kotlin {
    compilerOptions {
        allWarningsAsErrors.set(true)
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
