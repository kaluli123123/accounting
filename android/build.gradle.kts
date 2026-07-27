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

// SHORTCUT: freerasp 8.0.0's consumer-rules.pro ships a bare
// `-flattenpackagehierarchy` (no package arg), a global keep option AGP 9.0+
// rejects in library consumer rules (see
// https://github.com/talsec/Free-RASP-Flutter/issues/222). Strip it before
// AGP validates it so the build doesn't fail. Remove once freerasp ships a
// version without this line.
subprojects {
    if (name == "freerasp") {
        afterEvaluate {
            tasks.matching { it.name.contains("ConsumerProguardFiles") }.configureEach {
                doFirst {
                    val consumerRules = file("consumer-rules.pro")
                    if (consumerRules.exists()) {
                        val text = consumerRules.readText()
                        val patched = text.replace(
                            Regex("(?m)^-flattenpackagehierarchy\\s*$"),
                            "# -flattenpackagehierarchy",
                        )
                        if (patched != text) {
                            consumerRules.writeText(patched)
                        }
                    }
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
