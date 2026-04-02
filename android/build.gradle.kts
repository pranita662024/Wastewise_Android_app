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
}

subprojects {
    project.evaluationDependsOn(":app")
}

// --- SAFE NAMESPACE FIX ---
subprojects {
    fun applyNamespaceFix(p: Project) {
        if (p.plugins.hasPlugin("com.android.library") || p.plugins.hasPlugin("com.android.application")) {
            val android = p.extensions.findByName("android") as? com.android.build.gradle.BaseExtension
            if (android != null && android.namespace == null) {
                android.namespace = "com.wastewise.${p.name.replace("-", "_").replace(":", "_")}"
            }
        }
    }

    // Safety Net: Check if already evaluated to prevent the crash!
    if (state.executed) {
        applyNamespaceFix(this)
    } else {
        afterEvaluate {
            applyNamespaceFix(this)
        }
    }
}
// -----------------------------------

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}