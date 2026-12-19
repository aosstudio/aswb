#!/usr/bin/env bash
set -euo pipefail
run=${PWD%/checkout}
deps=$run/dependencies
export JAVA_HOME=$run/current-jbr SOURCE_DATE_EPOCH=1792051096
bazel=${run%/runs/*}/inputs/bazel/bazel_nojdk-9.3.0-linux-x86_64
shopt -s globstar nullglob
distdirs=("--distdir=$deps/distdir")
for dir in "$deps"/bcr-patches/* "$deps"/registry-adt/modules/*/*/{patches,overlay,overlay/**/*}; do
    if [[ -d $dir ]]; then distdirs+=("--distdir=$dir"); fi
done
"$bazel" --batch --output_user_root=/cache/bazel --output_base=/cache/base \
    --server_javabase="$JAVA_HOME" --ignore_all_rc_files build \
    --repository_disable_download "${distdirs[@]}" --lockfile_mode=off \
    --registry="file://localhost$deps/registry-adt" --override_module="re2=$deps/re2" \
    --override_repository="rules_java++toolchains+remotejdk25_linux=$deps/jbr-repository" \
    --override_repository="rules_jvm_external++maven+bazel_worker_maven=$deps/worker-maven" \
    --repo_env="GOPROXY=file://$deps/go-proxy" --repo_env=GOSUMDB=off \
    --repo_env="ANDROID_HOME=$PWD/prebuilts/studio/sdk/linux" --repo_env="ANDROID_NDK_HOME=$deps/ndk-28.2.13676358" \
    --java_runtime_version=local_jdk --tool_java_runtime_version=local_jdk \
    --java_language_version=25 --tool_java_language_version=25 --repo_env="JAVA_HOME=$JAVA_HOME" \
    --action_env="SOURCE_DATE_EPOCH=$SOURCE_DATE_EPOCH" --noincompatible_disallow_empty_glob \
    --incompatible_autoload_externally=+@rules_cc,+@rules_java,+py_runtime,+py_library,+py_binary,+py_test,+sh_library,+sh_binary,+sh_test,+proto_library,+ProtoInfo,+java_proto_library,+cc_proto_library,+java_lite_proto_library \
    --noincompatible_disable_autoloads_in_main_repo --define=always_true=true --define=grpc_no_ares=true \
    --//tools/base/bazel:without-vendor --worker_quit_after_build --jobs=4 --local_resources=memory=6600 \
    --symlink_prefix=/cache/bazel- \
    //tools/adt/idea/aswb:aswb_core_module //tools/adt/idea/aswb:aswb_plugin_xml

bin=/cache/bazel-bin/tools/adt/idea/aswb
cp "$bin/aswb_core_module.jar" /lib-out/aswb_core.jar
cp "$bin/aswb_plugin_xml.jar" /lib-out/aswb_core_plugin_xml.jar
