load("@rules_android//providers:providers.bzl", "AndroidBinaryNativeLibsInfo")

def _symbols(target, _ctx):
    if AndroidBinaryNativeLibsInfo not in target:
        return []
    libs = target[AndroidBinaryNativeLibsInfo].native_libs
    return [OutputGroupInfo(default = depset(transitive = libs.values()))]

native_symbols = aspect(implementation = _symbols)
