// The Android app of NeO Gallery: the app, and the core's Kotlin bindings with its native
// libraries, which `just core bindings` generates into core-bindings (never committed).
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "neo-gallery"
include(":app", ":core-bindings")
