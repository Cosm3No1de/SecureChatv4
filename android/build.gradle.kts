// android/build.gradle.kts

// 1. Plugins Actualizados (Ya funcionan)
plugins {
    id("com.android.application") version "8.7.2" apply false
    id("org.jetbrains.kotlin.android") version "2.1.0" apply false
}

// 2. Repositorios
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}



// 3. Configuración de Directorios
val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    // --- POLICÍA DE VERSIONES (EL FIX DEFINITIVO) ---
    // Esto obliga a las librerías a usar versiones estables
    project.configurations.all {
        resolutionStrategy {
            eachDependency {
                when (requested.group) {
                    "androidx.activity" -> useVersion("1.9.3") // Frena la versión 1.11.0
                    "androidx.browser" -> useVersion("1.8.0")  // Frena versiones inestables
                    "androidx.core" -> useVersion("1.13.1")    // Frena versiones inestables
                }
            }
        }
    }

    // --- SCRIPT DE COMPATIBILIDAD ANDROID 14 ---
    plugins.withId("com.android.library") {
        val android = extensions.getByName("android") as com.android.build.gradle.LibraryExtension
        if (android.namespace == null) {
            android.namespace = project.group.toString()
        }
        android.compileSdk = 36
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

// 4. Limpieza
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}