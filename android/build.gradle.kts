allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Release builds run `lintVital*` on every module; Android Lint currently crashes
// (NoSuchMethodError in its Kotlin analysis) on plugin sources such as firebase_core,
// failing `flutter build apk --release`. Skip these release-only lint tasks.
subprojects {
    tasks.matching { it.name.startsWith("lintVital") }.configureEach {
        enabled = false
    }
}

// Plugins pinned to an old compileSdk (video_thumbnail: 33) fail AGP's AAR metadata check
// against current AndroidX; compile them against at least API 36 (registered before
// evaluationDependsOn below, which evaluates the subprojects).
subprojects {
    afterEvaluate {
        extensions.findByType(com.android.build.api.dsl.LibraryExtension::class.java)?.let { android ->
            if ((android.compileSdk ?: 0) < 36) {
                android.compileSdk = 36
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