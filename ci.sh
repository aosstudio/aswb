#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
cache=$PWD/out/ci/downloads
mkdir -p "$cache"

fetch() {
    local url=$1 sha=$2 file="$cache/${1##*/}"
    if [[ -f $file ]] && echo "$sha  $file" | sha256sum --check --strict --status; then
        return
    fi
    curl --disable --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 4 "$url" -o "$file.part"
    echo "$sha  $file.part" | sha256sum --check --strict
    mv "$file.part" "$file"
}

case ${1:-} in
    lint)
        shellcheck ./*.sh
        fetch https://github.com/Kotlin/ktfmt/releases/download/v0.65.1/ktfmt-0.65.1-with-dependencies.jar \
            97caf2a7f78fe4d129e96b53d6df238d00540c2fc35cb930a86548ebfeb36da1
        java -jar "$cache/ktfmt-0.65.1-with-dependencies.jar" --google-style --enable-editorconfig --dry-run --set-exit-if-changed src
        ;;
    fetch)
        fetch https://github.com/aosstudio/studio/releases/download/v2026.2.2-1/aosstudio-x86_64-linux-gnu.tar.zst \
            e744a0b7448e30fccd067899c9dddaa3516710373c0c72a5eaf5154e7d112de3
        ;;
    build|verify)
        root=$(realpath "${2:?Expected Studio repository path}")
        run=$root/out/runs/actions
        app=$run/checkout/prebuilts/studio/intellij-sdk
        if [[ $1 == build ]]; then
            # The published IDE supplies the IntelliJ API and the verification runtime.
            mkdir -p "$app"
            tar --zstd -xf "$cache/aosstudio-x86_64-linux-gnu.tar.zst" --strip-components=1 -C "$app"
            cp "$root/assets/intellij-sdk.BUILD.bazel" "$app/BUILD.bazel"
            python3 "$run/checkout/tools/adt/idea/studio/mkspec.py" --path "$app" --out "$app/spec.bzl"
            ./build.sh "$run" "$app"
        else
            test_run=$(mktemp -d "$run/verify.XXXXXXXX")
            unzip -q out/aswb.zip -d "$test_run/plugins"
            bwrap --unshare-net --die-with-parent --ro-bind / / --proc /proc --dev /dev \
                --bind "$test_run" "$test_run" --bind "$run/tmp" /tmp \
                --ro-bind "$run/checkout" "$test_run/checkout" \
                --ro-bind "$run/dependencies" "$test_run/dependencies" \
                --setenv JAVA_TOOL_OPTIONS "-Dplugin.path=$test_run/plugins/aswb" \
                bash "$root/scripts/verify.sh" "$app" "$test_run"
            grep -q 'Loaded custom plugins:.*AOSStudio ASwB (' "$test_run"/gui.*/log/idea.log
        fi
        ;;
    *)
        echo "Usage: $0 {lint|fetch|build|verify} [studio-repository]" >&2
        exit 2
        ;;
esac
