# - itom software -
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2023, Institut fuer Technische Optik (ITO),
# Universitaet Stuttgart, Germany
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

#Hard Guard - Protect from x86 - 32 bit builds, which are currently not supported:
if (MSVC AND NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
  message(FATAL_ERROR "This project supports x64 builds only. Use Cmake configuration option -A x64 to set the architecture.")
endif()

# Root of the external superbuild sources. This file is include()d from the itomProject
# root CMakeLists.txt, so CMAKE_CURRENT_SOURCE_DIR points to the umbrella project and must
# not be used to locate files of this repository.
set(EXTERNAL_ROOT_DIR "${CMAKE_CURRENT_LIST_DIR}")

# Maximum number of parallel jobs (threads) used by every external build (make, ninja,
# b2, meson, MSBuild, vcpkg, Qt/QtWebEngine). Defaults to the number of logical cores
# of this machine; set it manually with -DEXTERNAL_PARALLEL_JOBS=<n>, e.g. if the build
# runs out of memory (QtWebEngine needs about 2-4 GB RAM per job). Remove it from the
# cache (-UEXTERNAL_PARALLEL_JOBS) to return to the number of cores.
include(ProcessorCount)
ProcessorCount(_external_nproc)
if(_external_nproc EQUAL 0)
    set(_external_nproc 1)
endif()
set(EXTERNAL_PARALLEL_JOBS ${_external_nproc} CACHE STRING
    "Maximum number of parallel jobs for building the external projects (default: number of cores)")
unset(_external_nproc)
if(NOT EXTERNAL_PARALLEL_JOBS MATCHES "^[1-9][0-9]*$")
    message(FATAL_ERROR "EXTERNAL_PARALLEL_JOBS must be a positive integer, got '${EXTERNAL_PARALLEL_JOBS}'.")
endif()
message(STATUS "External projects: ${EXTERNAL_PARALLEL_JOBS} parallel jobs (EXTERNAL_PARALLEL_JOBS)")

list(APPEND CMAKE_MODULE_PATH
    "${EXTERNAL_ROOT_DIR}/cmake"
    "${EXTERNAL_ROOT_DIR}/cmake/modules")

# Use BoostConfig.cmake shipped with Boost >= 1.70 instead of the removed FindBoost module.
# (include() pushes a policy scope, so this does not leak into the rest of the project.)
if(POLICY CMP0167)
    cmake_policy(SET CMP0167 NEW)
endif()

option(EXTERNAL_WITH_GSTREAMER "Find or build GStreamer (requires meson and ninja) and enable it in OpenCV (Linux/macOS only)." ON)
option(EXTERNAL_FFMPEG_GPL "Linux: build FFmpeg under the GPL with the H.264/H.265 encoders x264 and x265 (requires libx264-dev, libx265-dev, libnuma-dev; default: LGPL without them). Ignored on macOS and with EXTERNAL_EXPORT." OFF)
# Windows: FFmpeg, GStreamer and GLib (only needed by GStreamer) are not used. OpenCV's video I/O uses Media
# Foundation and DirectShow there (see external-macro-opencv.cmake).
if(WIN32 AND EXTERNAL_WITH_GSTREAMER)
    set(EXTERNAL_WITH_GSTREAMER OFF)
endif()
option(EXTERNAL_WITH_GLEW "Find or build GLEW (OpenGL extension loader, e.g. for the dispWindow plugin)." ON)
option(EXTERNAL_WITH_FFTW "Build FFTW (GPL, only used by plugins, e.g. FFTWfilters and WavePropagationMethods; not part of the itom packages)." ON)
option(EXTERNAL_WITH_LIBPTP2 "Build libptp2 (GPL, only used by the plugin DslrRemote2)." ON)

# MSYS2 is not needed by any external. If it is installed anyway, its MinGW-built
# headers/libs (e.g. a pacman-installed boost/zlib) are ABI-incompatible with the
# MSVC toolchain used here. If its bin directories are on PATH, CMake's
# find_package/find_library/find_path would otherwise also search its install tree
# (any "bin" dir on PATH makes CMake search its parent as a prefix too), which can
# silently resolve to the MSYS2 copy instead of the ones built under boost-host.
# Excluding its root here hides it from every find_* call in this project.
set(EXTERNAL_MSYS2_ROOT "C:/msys64" CACHE PATH
    "Root of the MSYS2 installation to exclude from CMake's find_* search")
if(EXISTS "${EXTERNAL_MSYS2_ROOT}")
    list(APPEND CMAKE_IGNORE_PREFIX_PATH "${EXTERNAL_MSYS2_ROOT}")
endif()

# Download the prebuilt externals first (EXTERNAL_DOWNLOAD_PREBUILT, see
# cmake/external_download.cmake). If Python3_EXECUTABLE is not set, the installed external
# Python (downloaded or built before) is also the interpreter of the external build
# (find_package(Python3) in external_config.cmake), so that no separate Python
# installation is needed.
include(external_prefix)
include(external_versions)
include(external_install_dirs)
include(external_download)
if(NOT Python3_EXECUTABLE)
    if(WIN32)
        set(_external_python_exe "${EXTERNAL_INSTALL_DIR_PYTHON}/python.exe")
    else()
        set(_external_python_exe "${EXTERNAL_INSTALL_DIR_PYTHON}/bin/python3")
    endif()
    if(EXISTS "${_external_python_exe}")
        message(STATUS "Python interpreter of the external build: ${_external_python_exe}")
        set(Python3_EXECUTABLE "${_external_python_exe}" CACHE FILEPATH
            "Python interpreter for the build of the externals" FORCE)
    endif()
    unset(_external_python_exe)
endif()

include(external_config)
include(external_prefix)
# versions first: some repository URLs contain the version (e.g. GLEW)
include(external_versions)
include(external_install_dirs)
include(external_repos)
include(external_modules)
include(external_components)
#include("${CMAKE_CURRENT_LIST_DIR}/cmake/external_macros.cmake") # check actual filename
include(external_macros)

set(FFMPEG_ROOT ${EXTERNAL_INSTALL_DIR_FFMPEG})

# Search the externals only in their install directories (3rdParty/<platform>): the
# checks below must not accept e.g. a system OpenCV or PCL as installed external.
# (Also sets CMAKE_PREFIX_PATH; see external_use_installed.cmake.)
include(external_use_installed)

message(STATUS "External Dependecies Found:")
message(STATUS "--------------------------- \n")

# macOS: the externals must not use libraries of Homebrew or MacPorts: they exist only for
# one architecture, require a newer macOS than EXTERNAL_OSX_DEPLOYMENT_TARGET and are
# missing on the computers that download the prebuilt externals. The checks below only
# accept the installed externals (pkg-config: only the .pc files below CMAKE_PREFIX_PATH),
# restored at the end of this file. lz4 (FLANN), xz and OpenSSL (Python) are built as
# externals instead.
if(APPLE)
    set(_external_saved_ignore_prefix_path "${CMAKE_IGNORE_PREFIX_PATH}")
    set(_external_saved_pkg_config_libdir "$ENV{PKG_CONFIG_LIBDIR}")
    list(APPEND CMAKE_IGNORE_PREFIX_PATH ${EXTERNAL_MACOS_IGNORE_PREFIXES})
    set(ENV{PKG_CONFIG_LIBDIR} "${EXTERNAL_MACOS_EMPTY_PKG_CONFIG_DIR}")

    # an installed library only counts if it contains all architectures (e.g. not after
    # a universal build that stopped before the merge step)
    function(_external_macos_complete out_var file)
        set(${out_var} FALSE PARENT_SCOPE)
        if(EXISTS "${file}" AND NOT EXTERNAL_FORCE_BUILD)
            execute_process(COMMAND lipo -archs "${file}" OUTPUT_VARIABLE _archs
                OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET)
            separate_arguments(_archs UNIX_COMMAND "${_archs}")
            foreach(_arch IN LISTS EXTERNAL_OSX_ARCHITECTURES)
                if(NOT _arch IN_LIST _archs)
                    return()
                endif()
            endforeach()
            set(${out_var} TRUE PARENT_SCOPE)
        endif()
    endfunction()

    set(EXTERNAL_DEPENDENCY_PYTHON "")
    _external_macos_complete(_external_ok "${EXTERNAL_INSTALL_DIR_OPENSSL}/lib/libssl.dylib")
    if(_external_ok)
        message(STATUS "OpenSSL v${EXTERNAL_VERSION_OPENSSL}: yes")
    else()
        message(STATUS "OpenSSL v${EXTERNAL_VERSION_OPENSSL}: no")
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        fetch_openssl()
        compile_openssl()
        list(APPEND EXTERNAL_DEPENDENCY_PYTHON openssl-host)
    endif()
    _external_macos_complete(_external_ok "${EXTERNAL_INSTALL_DIR_XZ}/lib/liblzma.dylib")
    if(_external_ok)
        message(STATUS "xz v${EXTERNAL_VERSION_XZ}: yes")
    else()
        message(STATUS "xz v${EXTERNAL_VERSION_XZ}: no")
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        fetch_xz()
        compile_xz()
        list(APPEND EXTERNAL_DEPENDENCY_PYTHON xz-host)
    endif()
    _external_macos_complete(_external_ok "${EXTERNAL_INSTALL_DIR_LZ4}/lib/liblz4.dylib")
    if(_external_ok)
        message(STATUS "lz4 v${EXTERNAL_VERSION_LZ4}: yes")
    else()
        message(STATUS "lz4 v${EXTERNAL_VERSION_LZ4}: no")
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        fetch_lz4()
        compile_lz4()
    endif()
    unset(_external_ok)
endif()

# Python is built first: its python executable (with the pip packages of
# EXTERNAL_PYTHON_PIP_PACKAGES, e.g. html5lib) is also used to build Qt/QtWebEngine.
# Like the other externals, Python, libusb and GenICam are only built if they are not
# installed yet (e.g. downloaded, see EXTERNAL_DOWNLOAD_PREBUILT) or with EXTERNAL_FORCE_BUILD.
# (Python: the pip packages are only installed when Python is built.)
if(WIN32)
    set(_external_python_exe "${EXTERNAL_INSTALL_DIR_PYTHON}/python.exe")
else()
    set(_external_python_exe "${EXTERNAL_INSTALL_DIR_PYTHON}/bin/python3")
endif()
if(EXISTS "${_external_python_exe}" AND NOT EXTERNAL_FORCE_BUILD)
    message(STATUS "Python v${EXTERNAL_VERSION_PYTHON}: yes")
    set(EXTERNAL_PYTHON_EXECUTABLE "${_external_python_exe}")
else()
    message(STATUS "Python v${EXTERNAL_VERSION_PYTHON}: no")
    fetch_python()
    compile_python()
    if(APPLE AND EXTERNAL_DEPENDENCY_PYTHON)
        add_dependencies(python-host ${EXTERNAL_DEPENDENCY_PYTHON})
    endif()
endif()
unset(_external_python_exe)
# itom must not be configured before the external Python is installed (otherwise it
# would not find Python, or with EXTERNAL_FIND_ONLY_INSTALLED=OFF another one).
if(NOT EXISTS "${EXTERNAL_PYTHON_EXECUTABLE}")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
endif()

# QtWebEngine (help viewer, plotlyPlot designer plugin) is always built. Require it
# here as well, so that a Qt without it is not accepted. If QtWebEngine is a separate
# project (Qt >= 6.12) and only QtWebEngine is missing, only qtwebengine-host is built
# (EXTERNAL_QT_WEBENGINE_ONLY), e.g. if the build of Qt is split into several steps.
find_package(Qt6 ${EXTERNAL_VERSION_QT} COMPONENTS ${EXTERNAL_QT_FIND_COMPONENTS} QUIET)
set(EXTERNAL_QT_WEBENGINE_ONLY OFF)
if(Qt6_FOUND)
    find_package(Qt6 ${EXTERNAL_VERSION_QT} COMPONENTS WebEngineWidgets QUIET)
    if(NOT Qt6_FOUND AND EXTERNAL_QT_SEPARATE_WEBENGINE)
        set(EXTERNAL_QT_WEBENGINE_ONLY ON)
    endif()
endif()
list(APPEND EXTERNAL_QT_FIND_COMPONENTS WebEngineWidgets)
# Qt is processed right after Python: if Qt is built, all other external projects are
# only built after Qt including QtWebEngine is completely built and installed (see the
# end of this file; only the downloads and Python may run before). This builds the long running Qt/QtWebEngine
# first, keeps the other builds from competing with it for cores and memory, and
# nothing else is built if Qt fails.
set(EXTERNAL_DEPENDENCY_AFTER_QT "")
if(NOT Qt6_FOUND)
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    if(EXTERNAL_QT_WEBENGINE_ONLY)
        message(STATUS "Qt v${EXTERNAL_VERSION_QT}: yes, QtWebEngine v${EXTERNAL_VERSION_QTWEBENGINE}: no")
    else()
        message(STATUS "Qt v${EXTERNAL_VERSION_QT}: no")
        fetch_qt()
    endif()
    compile_qt()
    set(EXTERNAL_DEPENDENCY_AFTER_QT ${EXTERNAL_QT_DONE_TARGET})
    set(EXTERNAL_DEPENDEDCY_VTK ${EXTERNAL_DEPENDEDCY_VTK} ${EXTERNAL_DEPENDENCY_AFTER_QT})
    set(EXTERNAL_DEPENDEDCY_PCL ${EXTERNAL_DEPENDEDCY_PCL} ${EXTERNAL_DEPENDENCY_AFTER_QT})
    set(EXTERNAL_REBUILD_VTK ON)
else(NOT Qt6_FOUND)
    message(STATUS "Qt v${EXTERNAL_VERSION_QT}: yes")
    qt_standard_project_setup()
endif(NOT Qt6_FOUND)

if(IS_DIRECTORY "${EXTERNAL_INSTALL_DIR_LIBUSB}/lib" AND NOT EXTERNAL_FORCE_BUILD)
    message(STATUS "libusb v${EXTERNAL_VERSION_LIBUSB}: yes")
else()
    message(STATUS "libusb v${EXTERNAL_VERSION_LIBUSB}: no")
    fetch_libusb()
    compile_libusb()
endif()

if(IS_DIRECTORY "${EXTERNAL_INSTALL_DIR_GENICAM}/library" AND NOT EXTERNAL_FORCE_BUILD)
    message(STATUS "GenICam v${EXTERNAL_VERSION_GENICAM}: yes")
else()
    message(STATUS "GenICam v${EXTERNAL_VERSION_GENICAM}: no")
    fetch_genicam()
    compile_genicam()
endif()

message(STATUS "CMAKE_SYSTEM_INCLUDE_PATH: ${CMAKE_SYSTEM_INCLUDE_PATH}")
message(STATUS "CMAKE_INCLUDE_PATH: ${CMAKE_INCLUDE_PATH}")

# FFmpeg: video backend of OpenCV on Linux/macOS; not used on Windows.
# License (see external-macro-ffmpeg.cmake): LGPL, or GPL with x264/x265 on Linux with
# EXTERNAL_FFMPEG_GPL. The externals of EXTERNAL_EXPORT are always LGPL.
set(EXTERNAL_FFMPEG_LICENSE LGPL)
if(EXTERNAL_FFMPEG_GPL)
    if(APPLE OR EXTERNAL_EXPORT)
        message(WARNING "EXTERNAL_FFMPEG_GPL is ignored on macOS and with EXTERNAL_EXPORT: FFmpeg is built under the LGPL.")
    else()
        set(EXTERNAL_FFMPEG_LICENSE GPL)
    endif()
endif()
if(WIN32)
    message(STATUS "FFmpeg: not used on Windows")
else()
    find_package(FFMPEG ${EXTERNAL_VERSION_FFMPEG} COMPONENTS ${EXTERNAL_FFMPEG_FIND_COMPONENTS} QUIET)
    # An installed FFmpeg of the externals with another license (e.g. of an older build with
    # --enable-nonfree) is built again; libavutil contains its license as text. OpenCV is
    # not rebuilt: the library names and the interface of FFmpeg do not change.
    set(_ffmpeg_rebuild_license FALSE)
    file(GLOB _ffmpeg_avutil
        "${EXTERNAL_INSTALL_DIR_FFMPEG}/lib/libavutil.so.*"
        "${EXTERNAL_INSTALL_DIR_FFMPEG}/lib/libavutil.*.dylib")
    if(FFMPEG_FOUND AND _ffmpeg_avutil)
        list(GET _ffmpeg_avutil 0 _ffmpeg_avutil)
        file(STRINGS "${_ffmpeg_avutil}" _ffmpeg_license REGEX "libavutil license: " LIMIT_COUNT 1)
        string(REGEX REPLACE ".*libavutil license: " "" _ffmpeg_license "${_ffmpeg_license}")
        if(_ffmpeg_license MATCHES "^LGPL")
            set(_ffmpeg_installed_license LGPL)
        elseif(_ffmpeg_license MATCHES "^GPL")
            set(_ffmpeg_installed_license GPL)
        else()
            set(_ffmpeg_installed_license "${_ffmpeg_license}")
        endif()
        if(NOT _ffmpeg_installed_license STREQUAL EXTERNAL_FFMPEG_LICENSE)
            message(STATUS "FFmpeg v${EXTERNAL_VERSION_FFMPEG}: installed with the license '${_ffmpeg_license}', built again (${EXTERNAL_FFMPEG_LICENSE})")
            set(_ffmpeg_rebuild_license TRUE)
        endif()
        unset(_ffmpeg_license)
        unset(_ffmpeg_installed_license)
    endif()
    unset(_ffmpeg_avutil)
    if(_ffmpeg_rebuild_license)
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        set(EXTERNAL_DEPENDENCY_OPENCV ${EXTERNAL_DEPENDENCY_OPENCV} ffmpeg-host)
        fetch_ffmpeg()
        compile_ffmpeg()
    elseif(NOT FFMPEG_FOUND)
        message(STATUS "FFmpeg v${EXTERNAL_VERSION_FFMPEG}: no")
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        set(EXTERNAL_REBUILD_OPENCV ON)
        set(EXTERNAL_DEPENDENCY_OPENCV ${EXTERNAL_DEPENDENCY_OPENCV} ffmpeg-host)
        fetch_ffmpeg()
        compile_ffmpeg()
    else()
        message(STATUS "FFmpeg v${EXTERNAL_VERSION_FFMPEG}: yes (${EXTERNAL_FFMPEG_LICENSE})")
    endif()
    unset(_ffmpeg_rebuild_license)
endif()


# GLib: only needed by GStreamer (Linux/macOS); not used on Windows. The system
# GLib is used if present (pkg-config glib-2.0), otherwise glib-host is built.
set(GLIB_FOUND FALSE)
if(NOT WIN32 AND EXTERNAL_WITH_GSTREAMER)
    find_package(PkgConfig QUIET)
    if(PKG_CONFIG_FOUND)
        pkg_check_modules(GLIB QUIET glib-2.0>=2.62 gobject-2.0 gio-2.0)
    endif()
endif()

# vcpkg only provides MSVC-ABI dependencies on Windows: lz4 for the FLANN build.
# On Linux/macOS it comes from the system package manager (see README.md).
find_package(FLANN ${EXTERNAL_VERSION_FLANN} QUIET)
if(WIN32 AND NOT FLANN_FOUND)
    fetch_vcpkg()
    compile_vcpkg()
endif()

set(EXTERNAL_REBUILD_GSTREAMER OFF)
if(WIN32 OR NOT EXTERNAL_WITH_GSTREAMER)
    # not needed
elseif(NOT GLIB_FOUND)
    message(STATUS "GLib v${EXTERNAL_VERSION_GLIB}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    # GStreamer must be (re)built against this GLib
    set(EXTERNAL_REBUILD_GSTREAMER ON)
    fetch_glib()
    compile_glib()
else()
    message(STATUS "GLib: yes (system)")
endif()

if(EXTERNAL_WITH_GSTREAMER)
    find_package(GStreamer ${EXTERNAL_VERSION_GSTREAMER} QUIET)
endif()
if(WIN32)
    message(STATUS "GStreamer: not used on Windows")
elseif(NOT EXTERNAL_WITH_GSTREAMER)
    message(STATUS "GStreamer: disabled (EXTERNAL_WITH_GSTREAMER=OFF)")
elseif(NOT GSTREAMER_FOUND OR EXTERNAL_REBUILD_GSTREAMER)

    message(STATUS "GStreamer v${EXTERNAL_VERSION_GSTREAMER}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    set(EXTERNAL_REBUILD_OPENCV ON)
    set(EXTERNAL_DEPENDENCY_OPENCV ${EXTERNAL_DEPENDENCY_OPENCV} gstreamer-host)
    fetch_gstreamer()
    compile_gstreamer()
else()
    message(STATUS "GStreamer v${EXTERNAL_VERSION_GSTREAMER}: yes")
endif()

# GLEW (OpenGL extension loader): built as glew-host if not found.
# Windows: only an installed glew-host is accepted (never e.g. an MSYS2/MinGW GLEW
# found via PATH); Linux/macOS: the system GLEW is used if present.
if(EXTERNAL_WITH_GLEW)
    if(WIN32)
        set(GLEW_FOUND FALSE)
        if(EXISTS "${EXTERNAL_INSTALL_DIR_GLEW}/include/GL/glew.h"
           AND EXISTS "${EXTERNAL_INSTALL_DIR_GLEW}/lib/glew32.lib")
            set(GLEW_FOUND TRUE)
        endif()
    else()
        find_package(GLEW QUIET)
    endif()
    if(NOT GLEW_FOUND)
        message(STATUS "GLEW v${EXTERNAL_VERSION_GLEW}: no")
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        fetch_glew()
        compile_glew()
    else()
        message(STATUS "GLEW v${EXTERNAL_VERSION_GLEW}: yes")
    endif()
else()
    message(STATUS "GLEW: disabled (EXTERNAL_WITH_GLEW=OFF)")
endif()

# FFTW: always the installed fftw-host (double and single precision with the thread
# functions in the libraries), never a system FFTW, whose thread functions are in
# separate libraries.
if(EXTERNAL_WITH_FFTW)
    if(EXISTS "${EXTERNAL_INSTALL_DIR_FFTW}/include/fftw3.h"
       AND EXISTS "${EXTERNAL_INSTALL_DIR_FFTW}/lib/cmake/fftw3/FFTW3Config.cmake"
       AND EXISTS "${EXTERNAL_INSTALL_DIR_FFTW}/lib/cmake/fftw3f/FFTW3fConfig.cmake")
        message(STATUS "FFTW v${EXTERNAL_VERSION_FFTW}: yes")
    else()
        message(STATUS "FFTW v${EXTERNAL_VERSION_FFTW}: no")
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        fetch_fftw()
        compile_fftw()
    endif()
else()
    message(STATUS "FFTW: disabled (EXTERNAL_WITH_FFTW=OFF)")
endif()

# libptp2 (Windows: Release and Debug library, see external-macro-libptp2.cmake)
if(EXTERNAL_WITH_LIBPTP2)
    if(EXISTS "${EXTERNAL_INSTALL_DIR_LIBPTP2}/lib/cmake/libptp2/libptp2Config.cmake"
       AND (NOT WIN32 OR EXISTS "${EXTERNAL_INSTALL_DIR_LIBPTP2}/lib/libptp2d.lib"))
        message(STATUS "libptp2 v${EXTERNAL_VERSION_LIBPTP2}: yes")
    else()
        message(STATUS "libptp2 v${EXTERNAL_VERSION_LIBPTP2}: no")
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        fetch_libptp2()
        compile_libptp2()
    endif()
else()
    message(STATUS "libptp2: disabled (EXTERNAL_WITH_LIBPTP2=OFF)")
endif()

find_package(OpenCV ${EXTERNAL_VERSION_OPENCV} QUIET)
# Windows: OpenCV is only complete with the Debug libraries as well (built by the
# build-debug/install-debug steps of opencv-host, see external-macro-opencv.cmake).
if(WIN32 AND OpenCV_FOUND AND NOT EXTERNAL_BUILD_TYPE STREQUAL "Debug")
    file(GLOB_RECURSE _opencv_debug_libs "${EXTERNAL_INSTALL_DIR_OPENCV}/opencv_core*d.lib")
    if(NOT _opencv_debug_libs)
        message(STATUS "OpenCV: Debug libraries are missing")
        set(OpenCV_FOUND FALSE)
    endif()
    unset(_opencv_debug_libs)
endif()
if(NOT OpenCV_FOUND OR EXTERNAL_REBUILD_OPENCV)
    message(STATUS "OpenCV v${EXTERNAL_VERSION_OPENCV}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)

    fetch_opencv()
    compile_opencv()

else(NOT OpenCV_FOUND OR EXTERNAL_REBUILD_OPENCV)
    message(STATUS "OpenCV v${EXTERNAL_VERSION_OPENCV}: yes")
endif(NOT OpenCV_FOUND OR EXTERNAL_REBUILD_OPENCV)

#builds on windows no problem // check linux
find_package(Eigen3 ${EXTERNAL_VERSION_EIGEN} NO_MODULE QUIET)
if(NOT TARGET Eigen3::Eigen)
    message(STATUS "Eigen v${EXTERNAL_VERSION_EIGEN}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    set(EXTERNAL_DEPENDEDCY_VTK ${EXTERNAL_DEPENDEDCY_VTK} eigen-host)
    set(EXTERNAL_DEPENDEDCY_PCL ${EXTERNAL_DEPENDEDCY_PCL} eigen-host)
    set(EXTERNAL_REBUILD_VTK ON)
    fetch_eigen()
    compile_eigen()
else(NOT TARGET Eigen3::Eigen)
    message(STATUS "Eigen v${EXTERNAL_VERSION_EIGEN}: yes")
endif(NOT TARGET Eigen3::Eigen)

find_package(Boost ${EXTERNAL_VERSION_BOOST} QUIET COMPONENTS filesystem iostreams)
if(Boost_FOUND)
    set(BOOST_FOUND TRUE)
endif(Boost_FOUND)

if(NOT BOOST_FOUND)
    message(STATUS "Boost v${EXTERNAL_VERSION_BOOST}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    set(EXTERNAL_DEPENDEDCY_VTK ${EXTERNAL_DEPENDEDCY_VTK} boost-host)
    set(EXTERNAL_DEPENDEDCY_PCL ${EXTERNAL_DEPENDEDCY_PCL} boost-host)
    set(EXTERNAL_REBUILD_VTK ON)
    fetch_boost()
    compile_boost()
else(NOT BOOST_FOUND)
    message(STATUS "Boost v${EXTERNAL_VERSION_BOOST}: yes")
endif(NOT BOOST_FOUND)

find_package(FLANN ${EXTERNAL_VERSION_FLANN} QUIET)
if(NOT FLANN_FOUND)
    message(STATUS "Flann v${EXTERNAL_VERSION_FLANN}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    set(EXTERNAL_DEPENDEDCY_VTK ${EXTERNAL_DEPENDEDCY_VTK} flann-host)
    set(EXTERNAL_DEPENDEDCY_PCL ${EXTERNAL_DEPENDEDCY_PCL} flann-host)
    set(EXTERNAL_REBUILD_VTK ON)
    fetch_flann()
    compile_flann()
    if(TARGET lz4-host)
        add_dependencies(flann-host lz4-host)
    endif()
else(NOT FLANN_FOUND)
    message(STATUS "Flann v${EXTERNAL_VERSION_FLANN}: yes")
endif(NOT FLANN_FOUND)

find_package(Qhull CONFIG QUIET)
if(NOT Qhull_FOUND)
    message(STATUS "Qhull v${EXTERNAL_VERSION_QHULL}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    set(EXTERNAL_DEPENDEDCY_PCL ${EXTERNAL_DEPENDEDCY_PCL} qhull-host)
    set(EXTERNAL_REBUILD_PCL ON)
    fetch_qhull()
    compile_qhull()
else()
    message(STATUS "Qhull v${EXTERNAL_VERSION_QHULL}: yes")
endif()

find_package(VTK QUIET)
if(NOT VTK_FOUND OR EXTERNAL_REBUILD_VTK)
    message(STATUS "VTK v${EXTERNAL_VERSION_VTK}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    set(EXTERNAL_DEPENDEDCY_VTK ${EXTERNAL_DEPENDEDCY_VTK} qhull-host)
    set(EXTERNAL_DEPENDEDCY_PCL ${EXTERNAL_DEPENDEDCY_PCL} qhull-host vtk-host)
    set(EXTERNAL_REBUILD_PCL ON)
    if(NOT TARGET qhull-host)
        fetch_qhull()
        compile_qhull()
    endif()
    fetch_vtk()
    compile_vtk()
    # OpenCV (viz module) uses VTK via VTK_DIR, but is set up before VTK above.
    if(TARGET opencv-host)
        add_dependencies(opencv-host vtk-host)
    endif()
else()
    message(STATUS "VTK v${EXTERNAL_VERSION_VTK}: yes")
endif()

find_package(PCL QUIET)
if(NOT PCL_FOUND OR EXTERNAL_REBUILD_PCL)
    message(STATUS "PCL v${EXTERNAL_VERSION_PCL}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    fetch_pcl()
    compile_pcl()
else()
    message(STATUS "PCL v${EXTERNAL_VERSION_PCL}: yes")
endif()

# Build order: all other external projects wait until Qt (including QtWebEngine) is
# built. add_dependencies() only defines the order; unlike DEPENDS it does not add a
# file dependency, so finished projects are not configured and built again whenever
# Qt is rebuilt. VTK and PCL link Qt and depend on it via DEPENDS (see above).
if(EXTERNAL_DEPENDENCY_AFTER_QT)
    # python-host is not in this list: it is built before Qt (Qt depends on it).
    foreach(_ep IN ITEMS libusb-host genicam-host ffmpeg-host vcpkg-host
            gstreamer-host opencv-host eigen-host boost-host flann-host qhull-host
            glew-host fftw-host libptp2-host glib-host pcap-host)
        if(TARGET ${_ep})
            add_dependencies(${_ep} ${EXTERNAL_DEPENDENCY_AFTER_QT})
        endif()
    endforeach()
    unset(_ep)
endif()

if(APPLE)
    set(CMAKE_IGNORE_PREFIX_PATH "${_external_saved_ignore_prefix_path}")
    set(ENV{PKG_CONFIG_LIBDIR} "${_external_saved_pkg_config_libdir}")
    unset(_external_saved_ignore_prefix_path)
    unset(_external_saved_pkg_config_libdir)
endif()

# EXTERNAL_EXPORT (Windows x64, Linux, macOS): the target external_export removes the files that itom
# does not need from 3rdParty/<platform> and packs it into one archive, after all external
# projects are built and installed (see EXTERNAL_EXPORT in cmake/external_macros.cmake):
#   cmake --build <build dir> --target external_export
if(EXTERNAL_EXPORT)
    add_custom_target(external_export
        COMMAND ${CMAKE_COMMAND} -DINSTALL_PREFIX=${EXTERNAL_INSTALL_PREFIX}
            -P ${EXTERNAL_ROOT_DIR}/script/external_export.cmake
        COMMENT "Packing ${EXTERNAL_INSTALL_PREFIX} into one archive (EXTERNAL_EXPORT)"
        USES_TERMINAL
        VERBATIM)
    get_property(_external_targets DIRECTORY PROPERTY BUILDSYSTEM_TARGETS)
    list(FILTER _external_targets INCLUDE REGEX "-host$")
    if(_external_targets)
        add_dependencies(external_export ${_external_targets})
    endif()
    unset(_external_targets)
endif()

external_write_env_script()

message(STATUS "\n")
