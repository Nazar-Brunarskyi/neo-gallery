// The plugins of both modules, at the versions of gradle/libs.versions.toml. The Kotlin plugin is
// declared only to set the Kotlin version: the Android plugin compiles Kotlin itself.
plugins {
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.android.library) apply false
    alias(libs.plugins.kotlin.android) apply false
    alias(libs.plugins.kotlin.compose) apply false
}
