#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
cache=$PWD/out/ci/downloads
mkdir -p "$cache"

fetch() {
    local url=$1 sha=$2 file="$cache/${1##*/}"
    if [[ ! -f $file ]]; then
        curl --fail --silent --show-error --location --proto '=https' --retry 4 "$url" -o "$file.part"
        mv "$file.part" "$file"
    fi
    echo "$sha  $file" | sha256sum --check --strict
}

case ${1:-} in
    lint)
        shellcheck ./*.sh
        fetch https://github.com/Kotlin/ktfmt/releases/download/v0.65.1/ktfmt-0.65.1-with-dependencies.jar \
            97caf2a7f78fe4d129e96b53d6df238d00540c2fc35cb930a86548ebfeb36da1
        java -jar "$cache/ktfmt-0.65.1-with-dependencies.jar" --google-style --enable-editorconfig --dry-run --set-exit-if-changed src
        ;;
    fetch)
        fetch https://github.com/aosstudio/studio/releases/download/latest/aosstudio-x86_64-linux-gnu.tar.zst \
            4ff5332e657bfadf04f1b85955d7da1fcd50983e4960edba51f731db5c013b3d
        fetch https://github.com/aosstudio/cidr/releases/download/latest/android-ndk.jar \
            c153ed4190ed8cbcbb3539b6a94dbcd2293b1885783f94924c528ddab7c3601e
        ;;
    build|verify)
        root=$(realpath "${2:?Expected Studio repository path}")
        run=$root/out/runs/actions
        app=$run/checkout/prebuilts/studio/intellij-sdk
        if [[ $1 == build ]]; then
            # The published IDE supplies the IntelliJ API and the verification runtime.
            mkdir -p "$app"
            tar --zstd -xf "$cache/aosstudio-x86_64-linux-gnu.tar.zst" --strip-components=1 -C "$app"
            install -Dm644 "$cache/android-ndk.jar" "$app/plugins/android-ndk/lib/android-ndk.jar"
            cp "$root/assets/intellij-sdk.BUILD.bazel" "$app/BUILD.bazel"
            python3 "$run/checkout/tools/adt/idea/studio/mkspec.py" --path "$app" --out "$app/spec.bzl"
            ./build.sh "$run" "$app"
        else
            test_run=$(mktemp -d "$run/verify.XXXXXXXX")
            ln -s "$run"/{checkout,dependencies} "$test_run/"
            unzip -q out/aswb.zip -d "$test_run/plugins"
            bwrap --unshare-net --die-with-parent --ro-bind / / --proc /proc --dev /dev \
                --bind "$test_run" "$test_run" --bind "$run/tmp" /tmp \
                --setenv JAVA_TOOL_OPTIONS "-Didea.plugins.path=$test_run/plugins" \
                bash "$root/scripts/verify.sh" "$app" "$test_run"
            grep -q 'Loaded custom plugins:.*AOSStudio ASwB (' "$test_run"/gui.*/log/idea.log
        fi
        ;;
    *)
        echo "Usage: $0 {lint|fetch|build|verify} [studio-repository]" >&2
        exit 2
        ;;
esac
