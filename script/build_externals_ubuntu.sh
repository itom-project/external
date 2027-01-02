#!/usr/bin/env bash
#
# Build the itom external dependencies (Python, FFmpeg, GStreamer, OpenCV, Qt, Eigen,
# Boost, FLANN, qhull, VTK, PCL, libusb, GenICam) on Ubuntu as part of itomProject.
#
# Usage: external/script/build_externals_ubuntu.sh [options]
# Run with --help for the list of options.
#
# Steps:
#   1. check (and optionally install) the required Ubuntu packages
#   2. configure itomProject with the external superbuild enabled
#   3. build all missing external projects
#   4. configure again, to verify that all externals are found now
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"   # itomProject root
BUILD_DIR="${SOURCE_DIR}/build"
BUILD_TYPE="Release"
JOBS="$(nproc)"
INSTALL_DEPS=0
CHECK_ONLY=0
GENERATOR=""
TARGET=""
PLATFORM=""
ALLOW_ROOT=0
EXTRA_CMAKE_ARGS=()

# ---------------------------------------------------------------------------------------
# Required Ubuntu packages (keep in sync with external/README.md)
# ---------------------------------------------------------------------------------------
PKGS_TOOLS=(build-essential meson ninja-build pkg-config nasm flex bison)
# only with -DEXTERNAL_FFMPEG_GPL=ON (FFmpeg under the GPL with x264 and x265; default: LGPL)
PKGS_FFMPEG_GPL=(libx264-dev libx265-dev libnuma-dev)
PKGS_FLANN=(liblz4-dev)
PKGS_LIBUSB=(libudev-dev)
PKGS_PYTHON_BOOST=(zlib1g-dev libssl-dev libffi-dev libbz2-dev liblzma-dev libzstd-dev
    libsqlite3-dev libreadline-dev uuid-dev)
PKGS_QT=(libglib2.0-dev libfontconfig1-dev libfreetype-dev libdbus-1-dev
    libx11-dev libx11-xcb-dev libxext-dev libxfixes-dev libxi-dev libxrender-dev libxt-dev
    libxcb1-dev libxcb-cursor-dev libxcb-glx0-dev libxcb-keysyms1-dev libxcb-image0-dev
    libxcb-shm0-dev libxcb-icccm4-dev libxcb-sync-dev libxcb-xfixes0-dev libxcb-shape0-dev
    libxcb-randr0-dev libxcb-render-util0-dev libxcb-util-dev libxcb-xinerama0-dev
    libxcb-xkb-dev libxkbcommon-dev libxkbcommon-x11-dev
    libgl1-mesa-dev libegl1-mesa-dev libglu1-mesa-dev libdrm-dev libgbm-dev)
PKGS_WEBENGINE=(gperf nodejs python3-html5lib libnss3-dev libxshmfence-dev libxkbfile-dev
    libxcomposite-dev libxdamage-dev libxrandr-dev libxtst-dev libxss-dev libasound2-dev
    libpulse-dev libcups2-dev libpci-dev libxcb-dri3-dev libxcursor-dev)
# optional: without them, OCaml is built from source to generate the FFTW codelets
# (about 3 minutes, see external/cmake/macros/external-macro-ocaml.cmake)
PKGS_FFTW=(ocaml-nox ocamlbuild ocaml-findlib libnum-ocaml-dev)

usage() {
    cat <<EOF
Usage: $(basename "$0") [options]

Options:
  -s, --source DIR       itomProject source directory (default: ${SOURCE_DIR})
  -b, --build DIR        build directory (default: ${BUILD_DIR})
  -t, --build-type TYPE  Release or Debug (default: ${BUILD_TYPE})
  -j, --jobs N           maximum number of parallel jobs of every external build
                         (EXTERNAL_PARALLEL_JOBS, default: ${JOBS} = number of cores).
                         Qt and QtWebEngine use fewer jobs if little RAM is available
                         (about 2.5 / 3 GB per job, see external/README.md).
  -G, --generator NAME   CMake generator (default: CMake's default, e.g. "Unix Makefiles")
      --target NAME      only build this target and its dependencies (e.g. qt-host or
                         qtwebengine-host), without the final verification. Used to split
                         the build into several steps (CI); externals that are already
                         installed in 3rdParty/<platform> are not built again.
      --platform NAME    EXTERNAL_PLATFORM_NAME (default: detected, e.g. Ubuntu2604 or
                         Debian13arm64), e.g. JetPack7arm64
      --install-deps     install missing Ubuntu packages with 'sudo apt install'
      --check-deps       only check the required Ubuntu packages and exit (with
                         --install-deps: install the missing packages and exit)
      --allow-root       allow running as root, e.g. in a container (apt-get is called
                         without sudo then)
  -D VAR=VALUE           additional CMake cache entry for the configuration, e.g.
                         -DEXTERNAL_CLEAN_BUILD=3 (can be given several times)
  -h, --help             show this help
EOF
}

die() {
    echo "ERROR: $*" >&2
    exit 1
}

is_positive_int() {
    [[ "$1" =~ ^[1-9][0-9]*$ ]]
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -s|--source) SOURCE_DIR="$2"; shift 2 ;;
        -b|--build) BUILD_DIR="$2"; shift 2 ;;
        -t|--build-type) BUILD_TYPE="$2"; shift 2 ;;
        -j|--jobs) JOBS="$2"; shift 2 ;;
        -G|--generator) GENERATOR="$2"; shift 2 ;;
        --target) TARGET="$2"; shift 2 ;;
        --platform) PLATFORM="$2"; shift 2 ;;
        --allow-root) ALLOW_ROOT=1; shift ;;
        -D) EXTRA_CMAKE_ARGS+=("-D$2"); shift 2 ;;
        -D*) EXTRA_CMAKE_ARGS+=("$1"); shift ;;
        --install-deps) INSTALL_DEPS=1; shift ;;
        --check-deps) CHECK_ONLY=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage; die "unknown option '$1'" ;;
    esac
done

SUDO=sudo
if [[ ${EUID} -eq 0 && ${ALLOW_ROOT} -eq 1 ]]; then
    SUDO=""
fi
[[ ${EUID} -ne 0 || ${ALLOW_ROOT} -eq 1 ]] || die "do not run this script as root (or with sudo); it calls sudo only \
for 'apt-get install' (--install-deps). A root-owned build directory can be fixed with
  sudo chown -R \$(id -un):\$(id -gn) <build directory>"
is_positive_int "${JOBS}" || die "--jobs must be a positive integer, got '${JOBS}'"
[[ -f "${SOURCE_DIR}/CMakeLists.txt" && -d "${SOURCE_DIR}/external" ]] \
    || die "'${SOURCE_DIR}' is not the itomProject source directory"

# ---------------------------------------------------------------------------------------
# 1. Ubuntu packages
# ---------------------------------------------------------------------------------------
PACKAGES=("${PKGS_TOOLS[@]}" "${PKGS_FLANN[@]}" "${PKGS_LIBUSB[@]}"
    "${PKGS_PYTHON_BOOST[@]}" "${PKGS_QT[@]}" "${PKGS_WEBENGINE[@]}")
for arg in "${EXTRA_CMAKE_ARGS[@]}"; do
    if [[ "${arg}" =~ ^-DEXTERNAL_FFMPEG_GPL(:BOOL)?=(ON|on|TRUE|true|YES|yes|1)$ ]]; then
        PACKAGES+=("${PKGS_FFMPEG_GPL[@]}")
    fi
done

for tool in cmake git python3; do
    command -v "${tool}" >/dev/null 2>&1 || die "'${tool}' not found (e.g. sudo apt install ${tool})"
done

is_installed() {
    dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q "install ok installed"
}

MISSING=()
for pkg in "${PACKAGES[@]}"; do
    is_installed "${pkg}" || MISSING+=("${pkg}")
done

# optional packages: installed with --install-deps, otherwise OCaml is built from source
MISSING_OPTIONAL=()
for pkg in "${PKGS_FFTW[@]}"; do
    is_installed "${pkg}" || MISSING_OPTIONAL+=("${pkg}")
done
if [[ ${#MISSING_OPTIONAL[@]} -gt 0 ]]; then
    if [[ ${INSTALL_DEPS} -eq 1 ]]; then
        MISSING+=("${MISSING_OPTIONAL[@]}")
    else
        echo "Optional packages for FFTW not installed (OCaml is built from source instead):"
        printf '  %s\n' "${MISSING_OPTIONAL[@]}"
    fi
fi

if [[ ${#MISSING[@]} -gt 0 ]]; then
    echo "Missing Ubuntu packages (${#MISSING[@]}):"
    printf '  %s\n' "${MISSING[@]}"
    if [[ ${INSTALL_DEPS} -eq 1 ]]; then
        ${SUDO} apt-get update
        ${SUDO} apt-get install -y "${MISSING[@]}"
    else
        echo
        echo "Install them with:"
        echo "  sudo apt install -y ${MISSING[*]}"
        echo "or re-run this script with --install-deps."
        exit 1
    fi
else
    echo "All required Ubuntu packages are installed."
fi

if [[ ${CHECK_ONLY} -eq 1 ]]; then
    exit 0
fi

# ---------------------------------------------------------------------------------------
# 2. Configure
# ---------------------------------------------------------------------------------------
CMAKE_ARGS=(
    -S "${SOURCE_DIR}"
    -B "${BUILD_DIR}"
    -DCMAKE_BUILD_TYPE="${BUILD_TYPE}"
    -DENABLE_ITOM_EXTERNAL=ON
    -DBUILD_ITOM_EXTERNAL=ON
    -DEXTERNAL_PARALLEL_JOBS="${JOBS}"
)
if [[ -n "${GENERATOR}" ]]; then
    CMAKE_ARGS+=(-G "${GENERATOR}")
fi
if [[ -n "${PLATFORM}" ]]; then
    CMAKE_ARGS+=(-DEXTERNAL_PLATFORM_NAME="${PLATFORM}")
fi
CMAKE_ARGS+=("${EXTRA_CMAKE_ARGS[@]}")

mkdir -p "${BUILD_DIR}"
LOG_DIR="${BUILD_DIR}/external-logs"
mkdir -p "${LOG_DIR}"

echo
echo "=== Configuring (log: ${LOG_DIR}/configure.log)"
cmake "${CMAKE_ARGS[@]}" 2>&1 | tee "${LOG_DIR}/configure.log"

# ---------------------------------------------------------------------------------------
# 3. Build the external projects
# ---------------------------------------------------------------------------------------
# Each external project already uses EXTERNAL_PARALLEL_JOBS jobs itself, so the top level
# build runs the projects one after another (--parallel 1);
# otherwise e.g. Qt and VTK would compile at the same time with all cores each.
echo
echo "=== Building externals (log: ${LOG_DIR}/build.log)"
BUILD_ARGS=(--build "${BUILD_DIR}" --config "${BUILD_TYPE}" --parallel 1)
if [[ -n "${TARGET}" ]]; then
    # the target only exists if its external is not installed yet
    if ! grep -qE "/${TARGET}\.dir$" "${BUILD_DIR}/CMakeFiles/TargetDirectories.txt"; then
        echo "Target ${TARGET} does not exist: it is already installed (or disabled)."
        exit 0
    fi
    BUILD_ARGS+=(--target "${TARGET}")
fi
START=$(date +%s)
cmake "${BUILD_ARGS[@]}" 2>&1 | tee "${LOG_DIR}/build.log"
END=$(date +%s)
echo "Build time: $(( (END - START) / 3600 ))h $(( (END - START) % 3600 / 60 ))min"

if [[ -n "${TARGET}" ]]; then
    echo "Target ${TARGET} is built (the other externals are not verified)."
    exit 0
fi

# ---------------------------------------------------------------------------------------
# 4. Configure again: all externals must be found now
# ---------------------------------------------------------------------------------------
echo
echo "=== Verifying (log: ${LOG_DIR}/verify.log)"
cmake "${CMAKE_ARGS[@]}" > "${LOG_DIR}/verify.log" 2>&1 || true
# status lines '<name> v<version>: <status>' of external_setup.cmake, e.g. 'yes',
# 'yes (LGPL)', 'no' or 'installed with the license ..., built again (LGPL)'
grep -E '^-- [^ ]+ v[0-9][0-9.]*: |: disabled' "${LOG_DIR}/verify.log" || true

if grep -qE '^-- [^ ]+ v[0-9][0-9.]*: (no|.*built again.*)$' "${LOG_DIR}/verify.log"; then
    echo
    echo "Some externals are still missing, see ${LOG_DIR}/verify.log." >&2
    exit 1
fi

# install folder 3rdParty/<platform> (EXTERNAL_INSTALL_ROOT, e.g. set with
# -DEXTERNAL_INSTALL_ROOT=..., and EXTERNAL_PLATFORM_NAME of the CMake cache)
cache_value() {
    sed -n "s/^$1:[A-Z]*=//p" "${BUILD_DIR}/CMakeCache.txt" 2>/dev/null | head -n 1
}
INSTALL_ROOT="$(cache_value EXTERNAL_INSTALL_ROOT)"
PLATFORM_NAME="$(cache_value EXTERNAL_PLATFORM_NAME)"
if [[ -n "${INSTALL_ROOT}" && -n "${PLATFORM_NAME}" ]]; then
    INSTALL_PREFIX="${INSTALL_ROOT}/${PLATFORM_NAME}"
else
    INSTALL_PREFIX="${INSTALL_ROOT:-${SOURCE_DIR}/3rdParty}"
fi

echo
echo "All externals are built and installed in ${INSTALL_PREFIX}."
echo "Before running itom, add their libraries to the library path:"
echo "  source ${BUILD_DIR}/external/itom_external_env.sh"
