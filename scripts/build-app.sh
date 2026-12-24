#!/bin/zsh

set -euo pipefail

SCRIPT_DIRECTORY="${0:A:h}"
PROJECT_DIRECTORY="${SCRIPT_DIRECTORY:h}"
OUTPUT_DIRECTORY="${PROJECT_DIRECTORY}/outputs"
APP_BUNDLE="${OUTPUT_DIRECTORY}/DesktopReach.app"
CONFIGURATION="${1:-release}"
BUILD_DIRECTORY="${PROJECT_DIRECTORY}/.build"
DEFAULT_SDK="$(xcrun --sdk macosx --show-sdk-path)"
FALLBACK_SDK="/Library/Developer/CommandLineTools/SDKs/MacOSX15.4.sdk"
SDK_PATH="${DEFAULT_SDK}"

# Some macOS point updates briefly leave the Command Line Tools compiler one
# patch ahead of the default SDK. The 15.4 SDK is a compatible local fallback.
COMPILER_VERSION="$(swift --version | sed -n '1s/.*Apple Swift version \([^ ]*\).*/\1/p')"
SDK_INTERFACE="${DEFAULT_SDK}/usr/lib/swift/Swift.swiftmodule/arm64e-apple-macos.swiftinterface"
if [[ -f "${SDK_INTERFACE}" ]]; then
    SDK_COMPILER_VERSION="$(sed -n '2s/.*Apple Swift version \([^ ]*\).*/\1/p' "${SDK_INTERFACE}")"
    if [[ -n "${SDK_COMPILER_VERSION}" && "${COMPILER_VERSION}" != "${SDK_COMPILER_VERSION}" && -d "${FALLBACK_SDK}" ]]; then
        SDK_PATH="${FALLBACK_SDK}"
    fi
fi

cd "${PROJECT_DIRECTORY}"

build_architecture() {
    local architecture="$1"
    local scratch_directory="${BUILD_DIRECTORY}/${architecture}"
    local triple="${architecture}-apple-macosx13.0"
    local build_arguments=(
        --disable-sandbox
        --cache-path "${BUILD_DIRECTORY}/cache"
        --config-path "${BUILD_DIRECTORY}/config"
        --security-path "${BUILD_DIRECTORY}/security"
        --scratch-path "${scratch_directory}"
        -c "${CONFIGURATION}"
        --sdk "${SDK_PATH}"
        --triple "${triple}"
    )

    env SDKROOT="${SDK_PATH}" \
        CLANG_MODULE_CACHE_PATH="${BUILD_DIRECTORY}/${architecture}-clang-module-cache" \
        SWIFTPM_MODULECACHE_OVERRIDE="${BUILD_DIRECTORY}/${architecture}-swiftpm-module-cache" \
        swift build "${build_arguments[@]}" --product DesktopReach >&2

    env SDKROOT="${SDK_PATH}" \
        CLANG_MODULE_CACHE_PATH="${BUILD_DIRECTORY}/${architecture}-clang-module-cache" \
        SWIFTPM_MODULECACHE_OVERRIDE="${BUILD_DIRECTORY}/${architecture}-swiftpm-module-cache" \
        swift build "${build_arguments[@]}" --show-bin-path
}

ARM64_BIN_DIRECTORY="$(build_architecture arm64)"
X86_64_BIN_DIRECTORY="$(build_architecture x86_64)"
UNIVERSAL_BINARY="${BUILD_DIRECTORY}/DesktopReach-universal"
lipo -create \
    "${ARM64_BIN_DIRECTORY}/DesktopReach" \
    "${X86_64_BIN_DIRECTORY}/DesktopReach" \
    -output "${UNIVERSAL_BINARY}"

if [[ "$(uname -m)" == "arm64" ]]; then
    ICON_RENDERER="${ARM64_BIN_DIRECTORY}/DesktopReach"
else
    ICON_RENDERER="${X86_64_BIN_DIRECTORY}/DesktopReach"
fi

if [[ "${APP_BUNDLE}" != "${PROJECT_DIRECTORY}/outputs/DesktopReach.app" ]]; then
    print -u2 "Unexpected app output path; stopping."
    exit 1
fi

rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"
cp "${UNIVERSAL_BINARY}" "${APP_BUNDLE}/Contents/MacOS/DesktopReach"
cp "${PROJECT_DIRECTORY}/Resources/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"
cp "${PROJECT_DIRECTORY}/Resources/PkgInfo" "${APP_BUNDLE}/Contents/PkgInfo"

ICONSET_DIRECTORY="${BUILD_DIRECTORY}/DesktopReach.iconset"
MASTER_ICON="${BUILD_DIRECTORY}/DesktopReach-AppIcon.png"
rm -rf "${ICONSET_DIRECTORY}"
mkdir -p "${ICONSET_DIRECTORY}"
"${ICON_RENDERER}" --render-app-icon "${MASTER_ICON}"
sips -z 16 16 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_16x16.png" >/dev/null
sips -z 32 32 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_16x16@2x.png" >/dev/null
sips -z 32 32 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_32x32.png" >/dev/null
sips -z 64 64 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_32x32@2x.png" >/dev/null
sips -z 128 128 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_128x128.png" >/dev/null
sips -z 256 256 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_128x128@2x.png" >/dev/null
sips -z 256 256 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_256x256.png" >/dev/null
sips -z 512 512 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_256x256@2x.png" >/dev/null
sips -z 512 512 "${MASTER_ICON}" --out "${ICONSET_DIRECTORY}/icon_512x512.png" >/dev/null
cp "${MASTER_ICON}" "${ICONSET_DIRECTORY}/icon_512x512@2x.png"
"${ICON_RENDERER}" --assemble-app-icon \
    "${ICONSET_DIRECTORY}" \
    "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "${APP_BUNDLE}"

print "Built ${APP_BUNDLE}"
