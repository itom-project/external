# - itom software
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2020, Institut fuer Technische Optik (ITO),
# Universitaet Stuttgart, Germany
#
# This file is part of itom and its software development toolkit (SDK).
#
# itom is free software; you can redistribute it and/or modify it
# under the terms of the GNU Library General Public Licence as published by
# the Free Software Foundation; either version 2 of the Licence, or (at
# your option) any later version.
#
# itom is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU Library
# General Public Licence for more details.
#
# You should have received a copy of the GNU Library General Public License
# along with itom. If not, see <http://www.gnu.org/licenses/>.

include(ExternalProject)

set(base "${CMAKE_BINARY_DIR}/external")
set_property(DIRECTORY PROPERTY EP_BASE ${base})
# All repositories are pinned to tags: do not run the git update step on every build,
# otherwise the dependent *-host projects are configured and built again each time.
# After changing a version in external_versions.cmake, configure once with
# -DEXTERNAL_UPDATE_DISCONNECTED=OFF (the new tag is not known locally; with
# CMake >= 3.27 the disconnected update stops with an error), or delete
# <build>/external/Source/<name>.
option(EXTERNAL_UPDATE_DISCONNECTED
    "Do not update the git checkouts of the external projects on every build." ON)
set_property(DIRECTORY PROPERTY EP_UPDATE_DISCONNECTED ${EXTERNAL_UPDATE_DISCONNECTED})

# This macro sets CMAKE_BUILD_TYPE if it is undefined
# and makes sure that the variable appears in the cache
macro(set_default_build_type build_type)
  if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE ${build_type})
  endif()
  set(CMAKE_BUILD_TYPE ${CMAKE_BUILD_TYPE} CACHE STRING "Build configuration type" FORCE)
endmacro()

set_default_build_type(Release)
set(EXTERNAL_BUILD_TYPE ${CMAKE_BUILD_TYPE})

set(EXTERNAL_PATCHES ${CMAKE_CURRENT_LIST_DIR}/patches)

find_package(Python3 COMPONENTS Interpreter REQUIRED)
find_package(Git REQUIRED)

set(EXTERNAL_DEPENDENCY_OPENCV opencv-fetch)
set(EXTERNAL_DEPENDEDCY_VTK vtk-fetch)
set(EXTERNAL_DEPENDEDCY_PCL pcl-fetch)
set(EXTERNAL_FLAG_BUILD_COMPLETE TRUE)

set(EXTERNAL_REBUILD_OPENCV OFF)
set(EXTERNAL_REBUILD_VTK OFF)
set(EXTERNAL_REBUILD_PCL OFF)

# Common arguments for all CMake based external projects.
# CMAKE_POLICY_VERSION_MINIMUM lets CMake >= 4.0 configure projects (eigen 3.4, flann,
# qhull, ...) that still declare cmake_minimum_required() < 3.5; older CMake ignores it.
set(EXTERNAL_CMAKE_COMMON_ARGS
    -DCMAKE_BUILD_TYPE:STRING=${EXTERNAL_BUILD_TYPE}
    -DCMAKE_POLICY_VERSION_MINIMUM:STRING=3.5
)
# List valued arguments of all CMake based external projects: they have to be passed with
# CMAKE_CACHE_ARGS (ExternalProject_Add), CMAKE_ARGS would split them at ';'.
set(EXTERNAL_CMAKE_COMMON_CACHE_ARGS "")
set(EXTERNAL_CMAKE_PRIMARY_ARCH_CACHE_ARGS "")

# macOS: minimum macOS version, architectures and search paths of all externals.
#
# EXTERNAL_OSX_DEPLOYMENT_TARGET: CMAKE_OSX_DEPLOYMENT_TARGET of itomProject (default 14.4,
#   see the top level CMakeLists.txt). Passed to every external (CMake:
#   CMAKE_OSX_DEPLOYMENT_TARGET, others: MACOSX_DEPLOYMENT_TARGET / -mmacosx-version-min).
# EXTERNAL_OSX_ARCHITECTURES (external_prefix.cmake): arm64;x86_64 builds universal binaries
#   (EXTERNAL_MACOS_UNIVERSAL). Most externals are built for all architectures at once
#   (CMake: CMAKE_OSX_ARCHITECTURES, compiler flags EXTERNAL_MACOS_ARCH_FLAGS). Externals
#   whose configuration depends on the architecture (e.g. the SIMD code of OpenCV, FFTW and
#   FFmpeg) are built for EXTERNAL_MACOS_PRIMARY_ARCH and then for every architecture of
#   EXTERNAL_MACOS_SECONDARY_ARCHS, whose installation is merged with lipo into the
#   installation (external_add_macos_arch_steps, script/external_lipo_merge.cmake).
#   The primary architecture is the one of the build machine. On Apple Silicon, the x86_64
#   builds run their configure checks with Rosetta 2 (softwareupdate --install-rosetta).
# Homebrew (and MacPorts): libraries of /opt/homebrew, /usr/local and /opt/local are never
#   used by the externals (CMAKE_IGNORE_PREFIX_PATH, PKG_CONFIG_LIBDIR of the non-CMake
#   projects): they only exist for one architecture, are built for the running macOS and
#   do not exist on the computers that download the prebuilt externals. Tools of Homebrew
#   (cmake, ninja, meson, nasm, pkg-config, ...) are still used.
set(EXTERNAL_MACOS_UNIVERSAL_ENV "")
set(EXTERNAL_MACOS_UNIVERSAL_FLAGS_ENV "")
set(EXTERNAL_MACOS_ARCH_FLAGS "")
if(APPLE)
    set(EXTERNAL_OSX_DEPLOYMENT_TARGET "${CMAKE_OSX_DEPLOYMENT_TARGET}")
    if(NOT EXTERNAL_OSX_DEPLOYMENT_TARGET)
        execute_process(COMMAND sw_vers -productVersion OUTPUT_VARIABLE EXTERNAL_OSX_DEPLOYMENT_TARGET
            OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET)
    endif()
    message(STATUS "External projects: macOS ${EXTERNAL_OSX_DEPLOYMENT_TARGET}, "
        "architectures ${EXTERNAL_OSX_ARCHITECTURES}")

    # primary architecture: the one of the build machine, if it is built
    set(EXTERNAL_MACOS_PRIMARY_ARCH "")
    if(CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(arm64|aarch64)$")
        set(_external_host_arch arm64)
    else()
        set(_external_host_arch x86_64)
    endif()
    if(_external_host_arch IN_LIST EXTERNAL_OSX_ARCHITECTURES)
        set(EXTERNAL_MACOS_PRIMARY_ARCH ${_external_host_arch})
    else()
        list(GET EXTERNAL_OSX_ARCHITECTURES 0 EXTERNAL_MACOS_PRIMARY_ARCH)
    endif()
    set(EXTERNAL_MACOS_SECONDARY_ARCHS ${EXTERNAL_OSX_ARCHITECTURES})
    list(REMOVE_DUPLICATES EXTERNAL_MACOS_SECONDARY_ARCHS)
    list(REMOVE_ITEM EXTERNAL_MACOS_SECONDARY_ARCHS ${EXTERNAL_MACOS_PRIMARY_ARCH})
    unset(_external_host_arch)

    # compiler flags of the non-CMake projects (autotools, meson, b2)
    foreach(_external_arch IN LISTS EXTERNAL_OSX_ARCHITECTURES)
        string(APPEND EXTERNAL_MACOS_ARCH_FLAGS " -arch ${_external_arch}")
    endforeach()
    string(STRIP "${EXTERNAL_MACOS_ARCH_FLAGS}" EXTERNAL_MACOS_ARCH_FLAGS)
    set(EXTERNAL_MACOS_MIN_FLAG "-mmacosx-version-min=${EXTERNAL_OSX_DEPLOYMENT_TARGET}")
    unset(_external_arch)

    list(APPEND EXTERNAL_CMAKE_COMMON_ARGS
        -DCMAKE_OSX_DEPLOYMENT_TARGET:STRING=${EXTERNAL_OSX_DEPLOYMENT_TARGET})
    set(EXTERNAL_MACOS_IGNORE_PREFIXES /opt/homebrew /usr/local /opt/local)
    list(APPEND EXTERNAL_CMAKE_COMMON_CACHE_ARGS
        "-DCMAKE_OSX_ARCHITECTURES:STRING=${EXTERNAL_OSX_ARCHITECTURES}"
        "-DCMAKE_IGNORE_PREFIX_PATH:STRING=${EXTERNAL_MACOS_IGNORE_PREFIXES}")
    # projects with external_add_macos_arch_steps(): the project itself is only built for
    # the primary architecture
    list(APPEND EXTERNAL_CMAKE_PRIMARY_ARCH_CACHE_ARGS
        "-DCMAKE_OSX_ARCHITECTURES:STRING=${EXTERNAL_MACOS_PRIMARY_ARCH}"
        "-DCMAKE_IGNORE_PREFIX_PATH:STRING=${EXTERNAL_MACOS_IGNORE_PREFIXES}")

    # Environment of the non-CMake projects: minimum macOS version, no pkg-config files of
    # Homebrew (PKG_CONFIG_LIBDIR replaces the default search path of pkg-config; the
    # projects prepend the pkg-config directories of the externals they need with
    # PKG_CONFIG_PATH). Usage: ${EXTERNAL_MACOS_UNIVERSAL_ENV} <further NAME=value> <command>
    set(EXTERNAL_MACOS_EMPTY_PKG_CONFIG_DIR "${CMAKE_BINARY_DIR}/external/pkgconfig-empty")
    file(MAKE_DIRECTORY "${EXTERNAL_MACOS_EMPTY_PKG_CONFIG_DIR}")
    set(EXTERNAL_MACOS_UNIVERSAL_ENV ${CMAKE_COMMAND} -E env
        MACOSX_DEPLOYMENT_TARGET=${EXTERNAL_OSX_DEPLOYMENT_TARGET}
        PKG_CONFIG_LIBDIR=${EXTERNAL_MACOS_EMPTY_PKG_CONFIG_DIR})
    # the same with the compiler and linker flags for all architectures (universal in one
    # build), e.g. for meson, which reads them at the first configuration
    set(_external_flags "${EXTERNAL_MACOS_ARCH_FLAGS} ${EXTERNAL_MACOS_MIN_FLAG}")
    set(EXTERNAL_MACOS_UNIVERSAL_FLAGS_ENV ${EXTERNAL_MACOS_UNIVERSAL_ENV}
        "CFLAGS=${_external_flags}" "CXXFLAGS=${_external_flags}"
        "OBJCFLAGS=${_external_flags}" "OBJCXXFLAGS=${_external_flags}"
        "LDFLAGS=${_external_flags}")
    unset(_external_flags)
endif()

# Make program used for the autotools based projects (FFmpeg, Python) on Unix.
if(UNIX)
    find_program(EXTERNAL_MAKE_EXECUTABLE NAMES gmake make)
endif()

# EXTERNAL_PARALLEL_JOBS (maximum number of parallel jobs of every external build)
# is defined at the beginning of external_setup.cmake.

# Build command for the CMake based external projects, replacing ExternalProject's
# default (which ignores any job limit). Works for single- and multi-config generators.
set(EXTERNAL_CMAKE_BUILD_COMMAND
    ${CMAKE_COMMAND} --build <BINARY_DIR> --config ${EXTERNAL_BUILD_TYPE} --parallel ${EXTERNAL_PARALLEL_JOBS})

#option(BUILD_ANDROID "Build for Android" OFF)
#option(BUILD_IOS_DEVICE "Build for iOS device" OFF)
#option(BUILD_IOS_SIMULATOR "Build for iOS simulator" OFF)

#set(toolchain_dir ${CMAKE_SOURCE_DIR}/toolchains)
#set(toolchain_ios_simulator ${toolchain_dir}/toolchain-ios-simulator.cmake)
#set(toolchain_ios_device ${toolchain_dir}/toolchain-ios-device.cmake)
#set(toolchain_android ${toolchain_dir}/toolchain-android.cmake)
#set(try_run_results_vtk_ios_simulator ${toolchain_dir}/vtk-try-run-results.cmake)
#set(try_run_results_vtk_ios_device ${toolchain_dir}/vtk-try-run-results.cmake)
#set(try_run_results_vtk_android ${toolchain_dir}/vtk-try-run-results.cmake)
#set(try_run_results_pcl_ios_simulator ${toolchain_dir}/pcl-try-run-results.cmake)
#set(try_run_results_pcl_ios_device ${toolchain_dir}/pcl-try-run-results.cmake)
#set(try_run_results_pcl_android ${toolchain_dir}/pcl-try-run-results.cmake)
