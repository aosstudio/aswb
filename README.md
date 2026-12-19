# AOSStudio ASwB

AOSStudio ASwB adds Bazel project import, query sync, build and debugging to AOSStudio. It is based on the [Android Studio with Bazel plugin](https://android.googlesource.com/platform/tools/adt/idea/+/20c7e9335f817f368be3e519d29805ffe00e6dcc/aswb/) and targets AOSStudio build `262.10968.63`.

## Install

In **Settings → Plugins**, open the gear menu, choose **Install Plugin from Disk**, select `aswb.zip` and restart the IDE. The plugin shares its ID with Bazel for Android Studio, so only one can be installed at a time. Bazel must be available to the IDE.

## Debug an Android app with JNI

1. Choose **Import Bazel Project** and select your workspace. Include the `android_binary` target in the project view and add `c` under `additional_languages` for C/C++ analysis.
2. Sync the project. New Android binary configurations in C/C++ projects use the standard APK build and enable native debugging by default. Keep debug information if you override the build flags.
3. Set a breakpoint in a JNI source file and debug the Android binary with the automatic debugger. ASwB collects the shared libraries from the APK build for AOSStudio CIDR.

Native symbol discovery targets Bazel 9 projects using `@rules_android` and the standard APK build. For a saved Mobile Install configuration, open **Run → Edit Configurations**, clear **Use incremental build and deployment optimization for development** and select **Enable native debugging**.

## License

The plugin and the AOSStudio changes are distributed under the [Apache License 2.0](LICENSE). The plugin archive includes attribution in `NOTICE`.
