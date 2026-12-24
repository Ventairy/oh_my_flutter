import org.gradle.api.tasks.InputFiles
import org.gradle.api.tasks.PathSensitive
import org.gradle.api.tasks.PathSensitivity
import org.gradle.process.CommandLineArgumentProvider

group = "dev.ventairy.oh_my_flutter"
version = "1.0-SNAPSHOT"

buildscript {
    val kotlinVersion = "2.4.20"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.3.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

val mockitoVersion = "5.21.0"
val mockitoAgent = configurations.create("mockitoAgent")

android {
    namespace = "dev.ventairy.oh_my_flutter"
    compileSdk = 36
    ndkVersion = "28.2.13676358"
    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/motion/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.directories.add("src/main/kotlin")
            kotlin.directories.add("../lib/src/gen/device_sim/android")
            kotlin.directories.add("../lib/src/gen/device_locale/android")
            kotlin.directories.add("../lib/src/gen/device_specs/android")
            kotlin.directories.add("../lib/src/gen/device_accelerometer/android")
            kotlin.directories.add("../lib/src/gen/device_camera/android")
            kotlin.directories.add("../lib/src/gen/sms/android")
        }
        getByName("test") {
            java.directories.add("src/test/kotlin")
        }
    }

    defaultConfig {
        minSdk = 26
    }

    testOptions {
        unitTests {
            isIncludeAndroidResources = true
            all {
                it.useJUnitPlatform()
                it.jvmArgumentProviders.add(
                    object : CommandLineArgumentProvider {
                        @get:InputFiles
                        @get:PathSensitive(PathSensitivity.RELATIVE)
                        val agentClasspath = mockitoAgent

                        override fun asArguments(): Iterable<String> =
                            listOf("-javaagent:${agentClasspath.asPath}")
                    },
                )

                it.outputs.upToDateWhen { false }

                it.testLogging {
                    events("passed", "skipped", "failed", "standardOut", "standardError")
                    showStandardStreams = true
                }
            }
        }
    }
}

dependencies {
    implementation("androidx.core:core:1.17.0")
    testImplementation("org.jetbrains.kotlin:kotlin-test-junit5")
    testImplementation("org.mockito:mockito-core:$mockitoVersion")
    add(mockitoAgent.name, "org.mockito:mockito-core:$mockitoVersion") {
        isTransitive = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
