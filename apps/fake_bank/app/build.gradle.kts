// Fake Bank (TR-SIM-01): one product flavor per imitated app, each with the REAL application id.
// Debug-signed only and never distributed; the release build type is disabled below.
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "dev.fakebank"
    compileSdk = 36

    defaultConfig {
        // Overridden by every flavor; kept for tooling.
        applicationId = "dev.fakebank.generic"
        minSdk = 26
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
        buildConfigField("String", "DEFAULT_WORKER_URL", "\"http://10.0.2.2:7070\"")
    }

    flavorDimensions += "bank"
    productFlavors {
        create("maybank") {
            dimension = "bank"
            applicationId = "com.maybank2u.life"
            buildConfigField("String", "APP_KEY", "\"maybank\"")
            resValue("string", "app_name", "Maybank (Fake)")
        }
        create("tng") {
            dimension = "bank"
            applicationId = "my.com.tngdigital.ewallet"
            buildConfigField("String", "APP_KEY", "\"tng\"")
            resValue("string", "app_name", "Touch 'n Go (Fake)".replace("'", "\\'"))
        }
        create("grab") {
            dimension = "bank"
            applicationId = "com.grabtaxi.passenger"
            buildConfigField("String", "APP_KEY", "\"grab\"")
            resValue("string", "app_name", "Grab (Fake)")
        }
        create("gwallet") {
            dimension = "bank"
            applicationId = "com.google.android.apps.walletnfcrel"
            buildConfigField("String", "APP_KEY", "\"gwallet\"")
            resValue("string", "app_name", "Google Wallet (Fake)")
        }
        create("generic") {
            dimension = "bank"
            applicationId = "dev.fakebank.generic"
            buildConfigField("String", "APP_KEY", "\"generic\"")
            resValue("string", "app_name", "Generic Bank (Fake)")
        }
    }

    buildTypes {
        getByName("debug") {
            isDebuggable = true
            signingConfig = signingConfigs.getByName("debug")
        }
        getByName("release") {
            // Never distributed: no release signing config exists.
            signingConfig = null
        }
    }

    buildFeatures {
        buildConfig = true
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    testOptions {
        unitTests.isReturnDefaultValues = true
    }

    lint {
        abortOnError = true
        checkReleaseBuilds = false
    }
}

kotlin {
    jvmToolchain(17)
}

// Debug only (TR-SIM-01): drop every release variant so nothing can be built for distribution.
androidComponents {
    beforeVariants(selector().withBuildType("release")) { variant ->
        variant.enable = false
    }
}

dependencies {
    // Unit tests run on the JVM where android.jar's org.json is a stub: use the real one.
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20180813")
}

// `./gradlew testDebugUnitTest` runs the JVM unit tests of all five flavors.
tasks.register("testDebugUnitTest") {
    group = "verification"
    description = "Runs debug unit tests for every Fake Bank flavor."
    dependsOn(listOf("Maybank", "Tng", "Grab", "Gwallet", "Generic").map { "test${it}DebugUnitTest" })
}
