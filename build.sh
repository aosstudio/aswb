#!/usr/bin/env bash
set -euo pipefail
run=$(realpath "${1:?Expected a prepared Studio run directory}")
studio=$(realpath "${2:?Expected AOSStudio home}")
cd "$(dirname "$0")"
export LC_ALL=C TZ=UTC
umask 022
mkdir -p out
case $(findmnt -no FSTYPE -T out) in tmpfs|ramfs) echo "Build on disk." >&2; exit 1 ;; esac
inputs=$(realpath "$run/../../inputs")
test -s "$run/checkout/prebuilts/studio/intellij-sdk/spec.bzl"
test -s "$studio/plugins/android-ndk/lib/android-ndk.jar"
grep -q '^AI-262\.10968\.63\.' "$studio/build.txt"
(cd "$inputs" && sha256sum --strict -c "$OLDPWD/inputs.sha256")
work=$(mktemp -d "$PWD/out/build.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
src=$work/aswb
mkdir -p "$src" "$work"/{home,tmp}
tar -xzf "$inputs/source/tools-adt-idea.tar.gz" -C "$work" aswb
for change in patches/*.patch; do
    patch -d "$src" -p1 --batch --forward --fuzz=0 < "$change"
done
cp src/BazelNativeSymbolFinder.kt "$src/aswb/src/com/google/idea/blaze/android/run/"
cp src/native_symbols.bzl "$src/aspect/"

# Restore the absolute paths recorded by Studio's Linux build container.
mount=$(readlink "$run/checkout/MODULE.bazel")
mount=${mount%/checkout/tools/base/bazel/toplevel.MODULE.bazel}
[[ $mount == /*/out/runs/* && ${mount##*/} == "${run##*/}" ]]
args=()
for plugin in android android-ndk design-tools test-recorder; do
    mkdir -p "$src/plugin_api/studio/$plugin"
    args+=(--ro-bind "$studio/plugins/$plugin/lib" "$mount/checkout/tools/adt/idea/aswb/plugin_api/studio/$plugin")
done
stage=$work/package/aswb
mkdir -p out/cache "$stage"/{aspect,lib}
bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --ro-bind /usr /usr --ro-bind /etc /etc --ro-bind /sys /sys \
    --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 --dev /dev --proc /proc \
    --ro-bind "$run" "$mount" --ro-bind "$inputs" "${mount%/runs/*}/inputs" \
    --ro-bind "$src" "$mount/checkout/tools/adt/idea/aswb" "${args[@]}" \
    --bind "$PWD/out/cache" /cache --bind "$stage/lib" /lib-out --bind "$work/home" /home/build --bind "$work/tmp" /tmp \
    --ro-bind "$PWD/compile.sh" /compile.sh --setenv HOME /home/build --setenv PATH /usr/bin:/bin \
    --setenv LC_ALL C.UTF-8 --setenv TZ UTC --chdir "$mount/checkout" bash /compile.sh

cp "$src"/aspect/{*.bzl,WORKSPACE} "$stage/aspect/"
cp "$src/aspect/BUILD.aspect" "$stage/aspect/BUILD.bazel"
cp "$src/LICENSE" NOTICE "$stage/"
(
    cd "$work/package"
    find aswb -type f -exec chmod 644 {} + -exec touch -d @315532802 {} +
    find aswb -type f | sort | zip -qX -0 ../aswb.zip -@
)
mv "$work/aswb.zip" out/aswb.zip
sha256sum out/aswb.zip
