# Build on Linux x86-64

Use the [AOSStudio Linux build](https://github.com/aosstudio/studio/blob/main/docs/build.md) for Studio 2026.2.2. Keep the completed `out/runs/<name>` directory, its sibling inputs under `out/inputs`, and the unpacked AOSStudio distribution with CIDR. The plugin uses that run's offline dependency cache, local JBR, IntelliJ export and Bazel workspace. A binary IDE installation alone is insufficient.

Run from the ASwB checkout on disk with Bash, GNU coreutils, findutils, findmnt, tar, gzip, patch, Bubblewrap and Info-ZIP. The host must allow unprivileged user namespaces.

```sh
run=../studio/out/runs/actions
./build.sh "$run" "$run/acceptance/AOSStudio"
```

The build verifies the pinned Bazel executable and AOSP source archive, extracts the ASwB subtree and applies the patches in a fresh directory. Bazel runs without network access and sees the Studio inputs as read-only. The installed IDE supplies compile-time APIs. The resulting `out/aswb.zip` contains the plugin JARs, Bazel aspects, license and attribution. The Bazel cache stays under `out/cache`.

## Check a new package

Install the ZIP in an isolated AOSStudio profile. Use a writable Bazel 9 workspace with an Android binary that calls a JNI method in a `cc_library`. Start with no generated `.aswb` directory or saved run configuration.

1. Import a project view with `c` in `additional_languages`. Run query sync and check that both targets appear.
2. Before enabling whole-project analysis, debug the generated Android binary configuration. Check that Bazel builds the APK and that the debugger resolves a breakpoint inside the JNI method without manually adding symbol paths.
3. Evaluate a local variable, step over a statement and detach. Confirm that the app remains running.
4. Enable analysis and check the C++ compiler path, ABI and Android API level against the selected NDK toolchain.
5. Restart the IDE with the same project. Verify the restored configuration and repeat sync and debugging. Check the IDE log for cache serialization or plugin initialization failures.

## Reproduce CI

Use the Studio source revision pinned in the workflow for the offline build environment. Initialize its `build-common` and `sdk` submodules and check out ASwB in the `aswb` subdirectory. Run these commands from the Studio checkout on Linux x86-64 with Docker, Python 3.14, a JDK, ShellCheck and curl.

```sh
./aswb/ci.sh lint
./aswb/ci.sh fetch
make fetch
bash ci/run-debian.sh bash -ec '
    scripts/cold.sh prepare out/runs/actions
    ./aswb/ci.sh build /workspace/studio
'
bash ci/run-debian.sh ./aswb/ci.sh verify /workspace/studio
```

The build environment and the Linux x86-64 glibc IDE used as the IntelliJ SDK both come from [AOSStudio v2026.2.2-1](https://github.com/aosstudio/studio/releases/tag/v2026.2.2-1). The fetch step checks the archive against the SHA-256 pinned in `ci.sh` before replacing a stale cached copy. Verification loads ASwB in an isolated profile and checks SDK isolation, the welcome window and the startup log for both bundled CIDR and ASwB.
