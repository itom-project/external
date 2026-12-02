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
# Windows: FFmpeg, GStreamer and GLib (only needed by GStreamer) are not used. OpenCV's video I/O uses Media
# Foundation and DirectShow there (see external-macro-opencv.cmake).
if(WIN32 AND EXTERNAL_WITH_GSTREAMER)
    set(EXTERNAL_WITH_GSTREAMER OFF)
endif()
option(EXTERNAL_WITH_GLEW "Find or build GLEW (OpenGL extension loader, e.g. for the dispWindow plugin)." ON)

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

include(external_config)
include(external_prefix)
# versions first: some repository URLs contain the version (e.g. GLEW)
include(external_versions)
include(external_repos)
include(external_modules)
include(external_components)
#include("${CMAKE_CURRENT_LIST_DIR}/cmake/external_macros.cmake") # check actual filename
include(external_macros)

set(FFMPEG_ROOT ${EXTERNAL_INSTALL_PREFIX}/ffmpeg-host)

# Prepend the install trees of the external projects, but keep any user given
# CMAKE_PREFIX_PATH (e.g. an existing Qt installation) as a fallback.
set(CMAKE_PREFIX_PATH
    ${EXTERNAL_INSTALL_PREFIX}/ffmpeg-host
    ${EXTERNAL_INSTALL_PREFIX}/ffmpeg-host/lib/pkgconfig
    ${EXTERNAL_INSTALL_PREFIX}/gstreamer-host
    ${EXTERNAL_INSTALL_PREFIX}/gstreamer-host/lib/pkgconfig
    ${EXTERNAL_INSTALL_PREFIX}/opencv-host/lib
    ${EXTERNAL_INSTALL_PREFIX}/opencv-host/lib/cmake/opencv4
    ${EXTERNAL_INSTALL_PREFIX}/qt-host
    ${EXTERNAL_INSTALL_PREFIX}/qt-host/lib/cmake/Qt6
    ${EXTERNAL_INSTALL_PREFIX}/qtads-host
    ${EXTERNAL_INSTALL_PREFIX}/vtk-host/lib/cmake
    ${EXTERNAL_INSTALL_PREFIX}/pcl-host
    ${EXTERNAL_INSTALL_PREFIX}/boost-host
    ${EXTERNAL_INSTALL_PREFIX}/flann-host
    ${EXTERNAL_INSTALL_PREFIX}/eigen-host
    ${EXTERNAL_INSTALL_PREFIX}/glew-host
    ${EXTERNAL_INSTALL_PREFIX}/glib-host
    ${EXTERNAL_INSTALL_PREFIX}/qhull-host
    ${EXTERNAL_INSTALL_PREFIX}/libusb-host
    ${CMAKE_PREFIX_PATH}
    )

message(STATUS "External Dependecies Found:")
message(STATUS "--------------------------- \n")

#builds on windows no problem // check linux
# QtWebEngine (help viewer, plotlyPlot designer plugin) is always built. Require it
# here as well, so that a Qt without it is rebuilt instead of accepted.
list(APPEND EXTERNAL_QT_FIND_COMPONENTS WebEngineWidgets)
find_package(Qt6 ${EXTERNAL_VERSION_QT} COMPONENTS ${EXTERNAL_QT_FIND_COMPONENTS} QUIET)
# Qt is processed first: if Qt is built, all other external projects are only built
# after Qt including QtWebEngine is completely built and installed (see the end of this
# file; only the downloads may run before). This builds the long running Qt/QtWebEngine
# first, keeps the other builds from competing with it for cores and memory, and
# nothing else is built if Qt fails.
set(EXTERNAL_DEPENDENCY_AFTER_QT "")
if(NOT Qt6_FOUND)
    message(STATUS "Qt v${EXTERNAL_VERSION_QT}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    fetch_qt()
    compile_qt()
    set(EXTERNAL_DEPENDENCY_AFTER_QT ${EXTERNAL_QT_DONE_TARGET})
    set(EXTERNAL_DEPENDEDCY_VTK ${EXTERNAL_DEPENDEDCY_VTK} ${EXTERNAL_DEPENDENCY_AFTER_QT})
    set(EXTERNAL_DEPENDEDCY_PCL ${EXTERNAL_DEPENDEDCY_PCL} ${EXTERNAL_DEPENDENCY_AFTER_QT})
    set(EXTERNAL_REBUILD_VTK ON)
    # the docking system links Qt: build it again together with Qt
    set(EXTERNAL_DEPENDENCY_QTADS ${EXTERNAL_DEPENDENCY_QTADS} ${EXTERNAL_DEPENDENCY_AFTER_QT})
    set(EXTERNAL_REBUILD_QTADS ON)
else(NOT Qt6_FOUND)
    message(STATUS "Qt v${EXTERNAL_VERSION_QT}: yes")
    qt_standard_project_setup()
endif(NOT Qt6_FOUND)

# Qt Advanced Docking System (docking system of the itom main window), found by its
# CMake package qtadvanceddocking-qt6. It is built again, whenever Qt is built.
find_package(qtadvanceddocking-qt6 ${EXTERNAL_VERSION_QTADS} QUIET)
if(NOT qtadvanceddocking-qt6_FOUND OR EXTERNAL_REBUILD_QTADS)
    message(STATUS "Qt Advanced Docking System v${EXTERNAL_VERSION_QTADS}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    fetch_qtads()
    compile_qtads()
else()
    message(STATUS "Qt Advanced Docking System v${EXTERNAL_VERSION_QTADS}: yes")
endif()

fetch_python()
compile_python()

#[[
Todo: remove python dependencies and install them later on via pip.
See existing Itom scripts for reference.
fetch_numpy()
compile_numpy()
]]

#builds on windows but no install files // check linux
fetch_libusb()
compile_libusb()

fetch_genicam()
compile_genicam()

message(STATUS "CMAKE_SYSTEM_INCLUDE_PATH: ${CMAKE_SYSTEM_INCLUDE_PATH}")
message(STATUS "CMAKE_INCLUDE_PATH: ${CMAKE_INCLUDE_PATH}")

# FFmpeg: video backend of OpenCV on Linux/macOS; not used on Windows.
if(WIN32)
    message(STATUS "FFmpeg: not used on Windows")
else()
    find_package(FFMPEG ${EXTERNAL_VERSION_FFMPEG} COMPONENTS ${EXTERNAL_FFMPEG_FIND_COMPONENTS} QUIET)
    if(NOT FFMPEG_FOUND)
        message(STATUS "FFmpeg v${EXTERNAL_VERSION_FFMPEG}: no")
        set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
        set(EXTERNAL_REBUILD_OPENCV ON)
        set(EXTERNAL_DEPENDENCY_OPENCV ${EXTERNAL_DEPENDENCY_OPENCV} ffmpeg-host)
        fetch_ffmpeg()
        compile_ffmpeg()
    else()
        message(STATUS "FFmpeg v${EXTERNAL_VERSION_FFMPEG}: yes")
    endif()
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
        if(EXISTS "${EXTERNAL_INSTALL_PREFIX}/glew-host/include/GL/glew.h"
           AND EXISTS "${EXTERNAL_INSTALL_PREFIX}/glew-host/lib/glew32.lib")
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

#does not build, problem with ffmpeg // check linux
find_package(OpenCV ${EXTERNAL_VERSION_OPENCV} QUIET)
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
else(NOT FLANN_FOUND)
    message(STATUS "Flann v${EXTERNAL_VERSION_FLANN}: yes")
endif(NOT FLANN_FOUND)

find_package(VTK QUIET)
if(NOT VTK_FOUND OR EXTERNAL_REBUILD_VTK)
    message(STATUS "VTK v${EXTERNAL_VERSION_VTK}: no")
    set(EXTERNAL_FLAG_BUILD_COMPLETE FALSE)
    set(EXTERNAL_DEPENDEDCY_VTK ${EXTERNAL_DEPENDEDCY_VTK} qhull-host)
    set(EXTERNAL_DEPENDEDCY_PCL ${EXTERNAL_DEPENDEDCY_PCL} qhull-host vtk-host)
    set(EXTERNAL_REBUILD_PCL ON)
    fetch_qhull()
    compile_qhull()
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
    foreach(_ep IN ITEMS python-host libusb-host genicam-host ffmpeg-host vcpkg-host
            gstreamer-host opencv-host eigen-host boost-host flann-host qhull-host
            glew-host glib-host pcap-host)
        if(TARGET ${_ep})
            add_dependencies(${_ep} ${EXTERNAL_DEPENDENCY_AFTER_QT})
        endif()
    endforeach()
    unset(_ep)
endif()

external_write_env_script()

message(STATUS "\n")
