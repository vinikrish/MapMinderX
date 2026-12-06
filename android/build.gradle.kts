allprojects {
    repositories {
        google()
        mavenCentral()
    }

    // flutter_google_places_sdk_android 0.2.2 declares Places SDK 5.1.1 but its
    // code still uses accessors that were removed in 5.x (place.address,
    // place.latLng, ...), so it does not compile against it. 4.4.1 is the last
    // 4.x release and has everything the plugin uses, including the new
    // Places API. Remove this when the plugin is updated for 5.x.
    configurations.all {
        resolutionStrategy.force(
            "com.google.android.libraries.places:places:4.4.1"
        )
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
