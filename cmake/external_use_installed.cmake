# - itom software
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2026, Institut fuer Technische Optik (ITO),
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

# Use the installed externals (ENABLE_ITOM_EXTERNAL=ON), built by the superbuild or
# downloaded, from ${EXTERNAL_INSTALL_PREFIX} (itomProject/3rdParty/<platform>) only.
#
# Included
# - by external_setup.cmake: its checks whether an external is already installed must
#   not accept e.g. a system OpenCV or PCL,
# - by the itomProject root CMakeLists.txt (in its scope, i.e. for itom, plugins and
#   designer plugins), with and without the superbuild (BUILD_ITOM_EXTERNAL).
#
# 1. CMAKE_PREFIX_PATH starts with the install directories of the externals.
# 2. EXTERNAL_FIND_ONLY_INSTALLED (default ON): find_package() searches package
#    configuration files (Qt6Config.cmake, OpenCVConfig.cmake, PCLConfig.cmake, ...)
#    only below ${EXTERNAL_INSTALL_PREFIX}: CMAKE_FIND_ROOT_PATH +
#    CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY; the package registries are not used.
#    Libraries, headers and programs (find_library, find_path, find_program and the
#    find modules using them, e.g. FindOpenGL) are still searched in the system, too.
# 3. Variables that are not covered by 2. point to the installed externals:
#    <Package>_DIR of the externals (also replaces values of an older cache, e.g. of
#    the former install directory <build>/external/Install), Qt_Prefix_DIR,
#    EIGEN_ROOT, Boost_INCLUDE_DIR, GenICam_Dir and Python (FindPython is a module).
# 4. external_check_installed_usage(), called at the end of the configuration, fails
#    if one of these packages was nevertheless found outside ${EXTERNAL_INSTALL_PREFIX}.

include(external_prefix)
include(external_versions)
include(external_install_dirs)
# Download the prebuilt externals into ${EXTERNAL_INSTALL_PREFIX}, if it does not exist
# yet and they are available (EXTERNAL_DOWNLOAD_PREBUILT), before they are searched.
include(external_download)

option(EXTERNAL_FIND_ONLY_INSTALLED
  "Find the packages of the externals (Qt, OpenCV, PCL, VTK, Boost, Python, ...) only in EXTERNAL_INSTALL_PREFIX (itomProject/3rdParty/<platform>)." ON)

# 0. Cached results of find_path / find_library / find_package (e.g. FFMPEG_avcodec_LIBRARY,
#    OpenCV_DIR) are not searched again, even if the file does not exist any more. Remove
#    entries that point into an installation of externals of this platform
#    (.../<platform>/...) that does not exist any more, e.g. after the externals were
#    moved (former <build>/external/Install) or replaced by downloaded ones.
get_cmake_property(_external_cache_vars CACHE_VARIABLES)
foreach(_var IN LISTS _external_cache_vars)
  get_property(_type CACHE ${_var} PROPERTY TYPE)
  if(NOT _type MATCHES "^(PATH|FILEPATH)$")
    continue()
  endif()
  set(_value "${${_var}}")
  if(IS_ABSOLUTE "${_value}" AND NOT EXISTS "${_value}"
      AND _value MATCHES "/${EXTERNAL_PLATFORM_NAME}/[^/]+-[0-9][^/]*(/|$)")
    unset(${_var} CACHE)
  endif()
endforeach()
unset(_external_cache_vars)
unset(_var)
unset(_type)
unset(_value)

# 1. search prefixes
set(CMAKE_PREFIX_PATH
  ${EXTERNAL_INSTALL_DIR_PYTHON}
  ${EXTERNAL_INSTALL_DIR_FFMPEG}
  ${EXTERNAL_INSTALL_DIR_FFMPEG}/lib/pkgconfig
  ${EXTERNAL_INSTALL_DIR_GSTREAMER}
  ${EXTERNAL_INSTALL_DIR_GSTREAMER}/lib/pkgconfig
  ${EXTERNAL_INSTALL_DIR_OPENCV}
  ${EXTERNAL_INSTALL_DIR_QT}
  ${EXTERNAL_INSTALL_DIR_QT}/lib/cmake/Qt6
  ${EXTERNAL_INSTALL_DIR_VTK}/lib/cmake
  ${EXTERNAL_INSTALL_DIR_PCL}
  ${EXTERNAL_INSTALL_DIR_BOOST}
  ${EXTERNAL_INSTALL_DIR_FLANN}
  ${EXTERNAL_INSTALL_DIR_EIGEN}
  ${EXTERNAL_INSTALL_DIR_GLEW}
  ${EXTERNAL_INSTALL_DIR_FFTW}
  ${EXTERNAL_INSTALL_DIR_GLIB}
  ${EXTERNAL_INSTALL_DIR_QHULL}
  ${EXTERNAL_INSTALL_DIR_LIBUSB}
  ${EXTERNAL_INSTALL_DIR_LIBPTP2}
  ${EXTERNAL_INSTALL_DIR_GENICAM}
  ${EXTERNAL_INSTALL_DIR_LZ4}
  ${EXTERNAL_INSTALL_DIR_XZ}
  ${EXTERNAL_INSTALL_DIR_OPENSSL}
  ${CMAKE_PREFIX_PATH})
list(REMOVE_DUPLICATES CMAKE_PREFIX_PATH)

# Without the superbuild (prebuilt / downloaded externals), name the missing externals
# before itom fails to find them.
if(NOT BUILD_ITOM_EXTERNAL)
  set(_external_missing "")
  foreach(_key IN ITEMS PYTHON QT OPENCV PCL VTK BOOST EIGEN FLANN QHULL)
    if(NOT IS_DIRECTORY "${EXTERNAL_INSTALL_DIR_${_key}}")
      string(APPEND _external_missing "\n  ${EXTERNAL_INSTALL_DIR_${_key}}")
    endif()
  endforeach()
  if(_external_missing)
    message(WARNING "The following externals are not installed in ${EXTERNAL_INSTALL_PREFIX} "
      "(BUILD_ITOM_EXTERNAL=OFF: download them or build them with "
      "BUILD_ITOM_EXTERNAL=ON):${_external_missing}")
  endif()
  unset(_external_missing)
  unset(_key)
endif()

# 2. package configuration files only from the installed externals
if(EXTERNAL_FIND_ONLY_INSTALLED)
  set(CMAKE_FIND_USE_PACKAGE_REGISTRY OFF)
  set(CMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY OFF)
  # a toolchain file (cross compilation) may already define a root path, e.g. a sysroot
  list(APPEND CMAKE_FIND_ROOT_PATH "${EXTERNAL_INSTALL_PREFIX}")
  list(REMOVE_DUPLICATES CMAKE_FIND_ROOT_PATH)
  set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
else()
  # the user package registry may point to the build tree of an external in another
  # build directory (e.g. Eigen's export(PACKAGE))
  set(CMAKE_FIND_USE_PACKAGE_REGISTRY OFF)
endif()

# _external_is_installed(<out_var> <path>): TRUE if <path> is below EXTERNAL_INSTALL_PREFIX
# (compared with and without resolving symbolic links, e.g. if a directory of an
# external in 3rdParty/<platform> is a link to another location)
function(_external_is_installed out_var path)
  foreach(_mode IN ITEMS ABSOLUTE REALPATH)
    get_filename_component(_prefix "${EXTERNAL_INSTALL_PREFIX}" ${_mode})
    get_filename_component(_path "${path}" ${_mode})
    string(FIND "${_path}/" "${_prefix}/" _pos)
    if(_pos EQUAL 0)
      set(${out_var} TRUE PARENT_SCOPE)
      return()
    endif()
  endforeach()
  set(${out_var} FALSE PARENT_SCOPE)
endfunction()

# _external_pin(<var> <file> <dir pattern> ...): sets the cache variable <var> to the
# first directory (glob patterns allowed) that contains <file> (relative path). If none
# exists (external not installed), a value of <var> outside EXTERNAL_INSTALL_PREFIX is
# removed from the cache, so that it is searched (and checked) again.
function(_external_pin var file)
  foreach(_pattern IN LISTS ARGN)
    file(GLOB _candidates LIST_DIRECTORIES true "${_pattern}")
    list(SORT _candidates)
    foreach(_dir IN LISTS _candidates)
      if(EXISTS "${_dir}/${file}")
        get_property(_doc CACHE ${var} PROPERTY HELPSTRING)
        if(NOT _doc)
          set(_doc "Directory of ${file} (installed external)")
        endif()
        set(${var} "${_dir}" CACHE PATH "${_doc}" FORCE)
        return()
      endif()
    endforeach()
  endforeach()
  if(DEFINED ${var} AND NOT "${${var}}" STREQUAL "" AND NOT "${${var}}" MATCHES "-NOTFOUND$")
    _external_is_installed(_installed "${${var}}")
    if(NOT _installed)
      unset(${var} CACHE)
    endif()
  endif()
endfunction()

# 3. package directories and variables of itom's CMake scripts
_external_pin(Qt6_DIR Qt6Config.cmake "${EXTERNAL_INSTALL_DIR_QT}/lib/cmake/Qt6")
_external_pin(Qt_Prefix_DIR lib/cmake/Qt6/Qt6Config.cmake "${EXTERNAL_INSTALL_DIR_QT}")
_external_pin(OpenCV_DIR OpenCVConfig.cmake
  "${EXTERNAL_INSTALL_DIR_OPENCV}"
  "${EXTERNAL_INSTALL_DIR_OPENCV}/lib/cmake/opencv*"
  "${EXTERNAL_INSTALL_DIR_OPENCV}/lib64/cmake/opencv*")
_external_pin(PCL_DIR PCLConfig.cmake
  "${EXTERNAL_INSTALL_DIR_PCL}/share/pcl-*"
  "${EXTERNAL_INSTALL_DIR_PCL}/cmake")
_external_pin(VTK_DIR vtk-config.cmake
  "${EXTERNAL_INSTALL_DIR_VTK}/lib/cmake/vtk-*"
  "${EXTERNAL_INSTALL_DIR_VTK}/lib64/cmake/vtk-*")
_external_pin(Boost_DIR BoostConfig.cmake "${EXTERNAL_INSTALL_DIR_BOOST}/lib/cmake/Boost-*")
# Boost on Windows: include/boost-<major>_<minor>/boost
_external_pin(Boost_INCLUDE_DIR boost/version.hpp
  "${EXTERNAL_INSTALL_DIR_BOOST}/include"
  "${EXTERNAL_INSTALL_DIR_BOOST}/include/boost-*")
_external_pin(Eigen3_DIR Eigen3Config.cmake
  "${EXTERNAL_INSTALL_DIR_EIGEN}/share/eigen3/cmake"
  "${EXTERNAL_INSTALL_DIR_EIGEN}/share/cmake/eigen3")
_external_pin(EIGEN_ROOT include/eigen3/Eigen/Core "${EXTERNAL_INSTALL_DIR_EIGEN}")
_external_pin(flann_DIR flann-config.cmake "${EXTERNAL_INSTALL_DIR_FLANN}/lib/cmake/flann")
_external_pin(Qhull_DIR QhullConfig.cmake "${EXTERNAL_INSTALL_DIR_QHULL}/lib/cmake/Qhull")
# GenICam SDK layout: library/CPP/include, library/CPP/lib/<platform>, bin/<platform>
_external_pin(GenICam_Dir library "${EXTERNAL_INSTALL_DIR_GENICAM}")
# FFTW_DIR: root directory of FFTW for itom's FindFFTW.cmake
_external_pin(FFTW_DIR include/fftw3.h "${EXTERNAL_INSTALL_DIR_FFTW}")
# find modules of PCLConfig.cmake (FindFLANN, FindQhull) use these hints
if(EXISTS "${EXTERNAL_INSTALL_DIR_FLANN}")
  set(FLANN_ROOT "${EXTERNAL_INSTALL_DIR_FLANN}")
endif()
if(EXISTS "${EXTERNAL_INSTALL_DIR_QHULL}")
  set(QHULL_ROOT "${EXTERNAL_INSTALL_DIR_QHULL}")
endif()

# Python: FindPython is a find module (find_program / find_library), so it is pinned
# by its root directory and interpreter; virtual environments, the Windows registry
# and macOS frameworks are not searched.
if(WIN32)
  set(_external_python_exe "${EXTERNAL_INSTALL_DIR_PYTHON}/python.exe")
else()
  set(_external_python_exe "${EXTERNAL_INSTALL_DIR_PYTHON}/bin/python3")
endif()
if(EXISTS "${_external_python_exe}")
  set(Python_ROOT_DIR "${EXTERNAL_INSTALL_DIR_PYTHON}" CACHE PATH
    "Path to the root directory of the Python installation" FORCE)
  set(Python_EXECUTABLE "${_external_python_exe}" CACHE FILEPATH
    "Python interpreter (installed external)" FORCE)
  set(Python_FIND_STRATEGY LOCATION)
  set(Python_FIND_REGISTRY NEVER)
  set(Python_FIND_FRAMEWORK NEVER)
  set(Python_FIND_VIRTUALENV STANDARD)
else()
  _external_pin(Python_ROOT_DIR "" "${EXTERNAL_INSTALL_DIR_PYTHON}")
  _external_pin(Python_EXECUTABLE "" "${_external_python_exe}")
endif()
unset(_external_python_exe)

# 4. external_check_installed_usage(): call it at the end of the configuration
function(external_check_installed_usage)
  if(NOT EXTERNAL_FIND_ONLY_INSTALLED)
    return()
  endif()
  set(_wrong "")
  foreach(_var IN ITEMS Qt6_DIR Qt_Prefix_DIR OpenCV_DIR PCL_DIR VTK_DIR Boost_DIR
      Boost_INCLUDE_DIR Eigen3_DIR EIGEN_ROOT flann_DIR Qhull_DIR GenICam_Dir
      Python_ROOT_DIR Python_EXECUTABLE _Python_EXECUTABLE _Python_LIBRARY_RELEASE
      _Python_INCLUDE_DIR)
    if(NOT DEFINED ${_var})
      continue()
    endif()
    set(_value "${${_var}}")
    if(_value STREQUAL "" OR _value MATCHES "-NOTFOUND$")
      continue()
    endif()
    _external_is_installed(_installed "${_value}")
    if(NOT _installed)
      string(APPEND _wrong "\n  ${_var} = ${_value}")
    endif()
  endforeach()
  if(_wrong)
    message(FATAL_ERROR "ENABLE_ITOM_EXTERNAL / EXTERNAL_FIND_ONLY_INSTALLED: the following "
      "packages were found outside of the installed externals in "
      "${EXTERNAL_INSTALL_PREFIX}:${_wrong}\n"
      "Install (build or download) the missing externals there, remove these entries "
      "from the CMake cache, or set EXTERNAL_FIND_ONLY_INSTALLED=OFF.")
  endif()
endfunction()
