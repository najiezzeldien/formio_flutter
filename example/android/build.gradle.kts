buildscript {
    extra.set("agp_version", "9.5.2")
    extra["kotlin_version"] = "2.4.21"
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    project.buildscript.configurations.getByName("classpath") {
        resolutionStrategy.eachDependency {
            if (requested.group == "org.jetbrains.kotlin" &&
                requested.name.startsWith("kotlin-gradle-plugin")
            ) {
                useVersion(rootProject.extra["kotlin_version"] as String)
            }
        }
    }

    listOf("com.android.application", "com.android.library").forEach { pluginId ->
        pluginManager.withPlugin(pluginId) {
            extensions.configure(com.android.build.api.variant.AndroidComponentsExtension::class.java) {
                finalizeDsl { ext ->
                    val androidExt = ext as com.android.build.api.dsl.CommonExtension
                    androidExt.compileSdk = 37
                    androidExt.compileSdkMinor = 2
                    androidExt.buildToolsVersion = "37.0.0"
                    androidExt.ndkVersion = "30.0.16248370"
                    if (androidExt.externalNativeBuild.cmake.path != null) {
                        androidExt.externalNativeBuild.cmake.version = "4.1.2"
                    }
                }
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
