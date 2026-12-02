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
set(EXTERNAL_DEPENDENCY_QTADS qtads-fetch)
set(EXTERNAL_DEPENDEDCY_VTK vtk-fetch)
set(EXTERNAL_DEPENDEDCY_PCL pcl-fetch)
set(EXTERNAL_FLAG_BUILD_COMPLETE TRUE)

set(EXTERNAL_REBUILD_OPENCV OFF)
set(EXTERNAL_REBUILD_QTADS OFF)
set(EXTERNAL_REBUILD_VTK OFF)
set(EXTERNAL_REBUILD_PCL OFF)

# Common arguments for all CMake based external projects.
# CMAKE_POLICY_VERSION_MINIMUM lets CMake >= 4.0 configure projects (eigen 3.4, flann,
# qhull, ...) that still declare cmake_minimum_required() < 3.5; older CMake ignores it.
set(EXTERNAL_CMAKE_COMMON_ARGS
    -DCMAKE_BUILD_TYPE:STRING=${EXTERNAL_BUILD_TYPE}
    -DCMAKE_POLICY_VERSION_MINIMUM:STRING=3.5
)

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
