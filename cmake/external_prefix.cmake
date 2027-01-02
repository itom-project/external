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

# Platform name (EXTERNAL_PLATFORM_NAME), e.g. Win11x64 or Ubuntu2604.
#
# Build, stamp, temporary and install directories of the externals are separated per
# platform; downloads and sources are shared (same versions for all platforms):
#   ${base}/Download/<project>                 (shared)
#   ${base}/Source/<name>                      (shared)
#   ${base}/Build/<platform>/<project>
#   ${base}/Stamp/<platform>/<project>         (*-fetch projects: ${base}/Stamp/<project>)
#   ${base}/tmp/<platform>/<project>
#   ${EXTERNAL_INSTALL_ROOT}/<platform>/<name>-<version>
# with ${base} = <build>/external. The installed externals are not part of a build
# directory: EXTERNAL_INSTALL_ROOT defaults to itomProject/3rdParty, so all build
# directories (e.g. Debug and Release) use the same externals, and prebuilt externals
# (e.g. downloaded for Windows) can be placed there instead of building them.
#
# This file is also included without the superbuild (BUILD_ITOM_EXTERNAL=OFF, only
# EXTERNAL_PLATFORM_NAME, EXTERNAL_INSTALL_ROOT and EXTERNAL_INSTALL_PREFIX are needed then).
#
# For cross compilation, the toolchain file defines EXTERNAL_PLATFORM_NAME. Otherwise it
# is detected from the target system:
#   Windows: Win<10|11><arch>        (e.g. Win11x64)
#   Linux:   <ID><VERSION_ID>[<arch>] from /etc/os-release, the architecture only if it
#            is not x86_64 (e.g. Ubuntu2604, Debian13arm64)
#   macOS:   macOS<major version of the deployment target><arch>, with <arch> "universal"
#            for arm64 and x86_64 (EXTERNAL_OSX_ARCHITECTURES, default), e.g.
#            macOS14universal, or the only architecture, e.g. macOS14arm64
#
# macOS: the externals are built as universal binaries (arm64 and x86_64) for the
# minimum macOS version CMAKE_OSX_DEPLOYMENT_TARGET (itomProject sets 14.4, the minimum
# of Qt 6.12, if it is empty), so that the prebuilt externals run on Apple Silicon and
# Intel Macs (macOS 26 is the last macOS for Intel Macs).
if(APPLE)
  set(EXTERNAL_OSX_ARCHITECTURES "arm64;x86_64" CACHE STRING
    "macOS: architectures of the externals; arm64;x86_64 builds universal binaries (platform macOS<version>universal), a single architecture (e.g. arm64) only this one.")
  set(_external_osx_archs ${EXTERNAL_OSX_ARCHITECTURES})
  list(REMOVE_DUPLICATES _external_osx_archs)
  list(LENGTH _external_osx_archs _external_osx_archs_count)
  if(_external_osx_archs_count EQUAL 0)
    message(FATAL_ERROR "EXTERNAL_OSX_ARCHITECTURES must not be empty (e.g. arm64;x86_64 or arm64).")
  endif()
  foreach(_external_osx_arch IN LISTS _external_osx_archs)
    if(NOT _external_osx_arch MATCHES "^(arm64|x86_64)$")
      message(FATAL_ERROR "EXTERNAL_OSX_ARCHITECTURES: unsupported architecture '${_external_osx_arch}' (arm64, x86_64).")
    endif()
  endforeach()
  # TRUE: every external contains arm64 and x86_64
  if(_external_osx_archs_count GREATER 1)
    set(EXTERNAL_MACOS_UNIVERSAL TRUE)
  else()
    set(EXTERNAL_MACOS_UNIVERSAL FALSE)
  endif()
  unset(_external_osx_archs)
  unset(_external_osx_archs_count)
  unset(_external_osx_arch)
endif()

function(_external_detect_platform_name out_var)
  # architecture
  set(_arch "${CMAKE_SYSTEM_PROCESSOR}")
  if(WIN32 AND CMAKE_GENERATOR_PLATFORM)
    set(_arch "${CMAKE_GENERATOR_PLATFORM}")
  endif()
  if(APPLE)
    if(EXTERNAL_MACOS_UNIVERSAL)
      set(_arch "universal")
    else()
      set(_arch "${EXTERNAL_OSX_ARCHITECTURES}")
    endif()
  endif()
  string(TOLOWER "${_arch}" _arch)
  if(_arch MATCHES "^(amd64|x86_64|x64)$")
    set(_arch "x64")
  elseif(_arch MATCHES "^(aarch64|arm64)$")
    set(_arch "arm64")
  elseif(_arch MATCHES "^(i[3-6]86|x86|win32)$")
    set(_arch "x86")
  endif()

  if(CMAKE_SYSTEM_NAME STREQUAL "Windows")
    # Windows 11 has the build number >= 22000 (CMAKE_SYSTEM_VERSION 10.0.<build>)
    set(_win "Win10")
    if(CMAKE_SYSTEM_VERSION MATCHES "^10\\.0\\.([0-9]+)" AND CMAKE_MATCH_1 GREATER_EQUAL 22000)
      set(_win "Win11")
    endif()
    set(_name "${_win}${_arch}")
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND NOT CMAKE_CROSSCOMPILING AND EXISTS "/etc/os-release")
    file(STRINGS "/etc/os-release" _os_release)
    set(_id "Linux")
    set(_version "")
    foreach(_line IN LISTS _os_release)
      if(_line MATCHES "^ID=\"?([^\"]*)\"?$")
        set(_id "${CMAKE_MATCH_1}")
      elseif(_line MATCHES "^VERSION_ID=\"?([^\"]*)\"?$")
        set(_version "${CMAKE_MATCH_1}")
      endif()
    endforeach()
    # ubuntu -> Ubuntu, 26.04 -> 2604
    string(SUBSTRING "${_id}" 0 1 _first)
    string(SUBSTRING "${_id}" 1 -1 _rest)
    string(TOUPPER "${_first}" _first)
    string(REPLACE "." "" _version "${_version}")
    set(_name "${_first}${_rest}${_version}")
    if(NOT _arch STREQUAL "x64")
      string(APPEND _name "${_arch}")
    endif()
  elseif(APPLE)
    string(REGEX MATCH "^[0-9]+" _major "${CMAKE_OSX_DEPLOYMENT_TARGET}")
    if(NOT _major)
      execute_process(COMMAND sw_vers -productVersion OUTPUT_VARIABLE _ver
        OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET)
      string(REGEX MATCH "^[0-9]+" _major "${_ver}")
    endif()
    set(_name "macOS${_major}${_arch}")
  else()
    # e.g. cross compilation without EXTERNAL_PLATFORM_NAME in the toolchain file
    set(_name "${CMAKE_SYSTEM_NAME}${_arch}")
  endif()
  set(${out_var} "${_name}" PARENT_SCOPE)
endfunction()

if(NOT EXTERNAL_PLATFORM_NAME)
  _external_detect_platform_name(_external_platform_name)
  set(EXTERNAL_PLATFORM_NAME "${_external_platform_name}" CACHE STRING
    "Platform name of the external builds (directory below Build, Stamp and Install), e.g. Win11x64 or Ubuntu2604. Set by the toolchain file for cross compilation.")
  set(_EXTERNAL_PLATFORM_NAME_DETECTED "${_external_platform_name}" CACHE INTERNAL "")
  unset(_external_platform_name)
elseif(APPLE)
  # macOS: the detected name depends on CMAKE_OSX_DEPLOYMENT_TARGET and
  # EXTERNAL_OSX_ARCHITECTURES. Follow a change of them, unless the name was set by hand
  # (a name of an older build directory without _EXTERNAL_PLATFORM_NAME_DETECTED was
  # detected, if it has the form macOS<version><arch>).
  _external_detect_platform_name(_external_platform_name)
  if(NOT EXTERNAL_PLATFORM_NAME STREQUAL _external_platform_name AND
     (EXTERNAL_PLATFORM_NAME STREQUAL "${_EXTERNAL_PLATFORM_NAME_DETECTED}" OR
      (NOT DEFINED _EXTERNAL_PLATFORM_NAME_DETECTED AND
       EXTERNAL_PLATFORM_NAME MATCHES "^macOS[0-9]+(arm64|x64|universal)$")))
    message(STATUS "External projects: platform ${EXTERNAL_PLATFORM_NAME} changed to ${_external_platform_name} (CMAKE_OSX_DEPLOYMENT_TARGET, EXTERNAL_OSX_ARCHITECTURES)")
    set_property(CACHE EXTERNAL_PLATFORM_NAME PROPERTY VALUE "${_external_platform_name}")
    set(EXTERNAL_PLATFORM_NAME "${_external_platform_name}")
    set(_EXTERNAL_PLATFORM_NAME_DETECTED "${_external_platform_name}" CACHE INTERNAL "")
  elseif(EXTERNAL_PLATFORM_NAME STREQUAL _external_platform_name)
    set(_EXTERNAL_PLATFORM_NAME_DETECTED "${_external_platform_name}" CACHE INTERNAL "")
  endif()
  unset(_external_platform_name)
endif()

# itomProject/3rdParty (this file is itomProject/external/cmake/external_prefix.cmake)
get_filename_component(_external_default_install_root "${CMAKE_CURRENT_LIST_DIR}/../../3rdParty" ABSOLUTE)
set(EXTERNAL_INSTALL_ROOT "${_external_default_install_root}" CACHE PATH
  "Root directory of the installed (built or downloaded) externals; they are installed to <root>/<platform>/<name>-<version>.")
unset(_external_default_install_root)
set(EXTERNAL_INSTALL_PREFIX ${EXTERNAL_INSTALL_ROOT}/${EXTERNAL_PLATFORM_NAME})

get_property(_external_prefix_reported GLOBAL PROPERTY EXTERNAL_PREFIX_REPORTED)
if(NOT _external_prefix_reported)
  message(STATUS "External projects: platform ${EXTERNAL_PLATFORM_NAME}, installed in ${EXTERNAL_INSTALL_PREFIX}")
  set_property(GLOBAL PROPERTY EXTERNAL_PREFIX_REPORTED TRUE)
endif()
unset(_external_prefix_reported)

if(DEFINED base)
  set(EXTERNAL_SOURCE_PREFIX ${base}/Source)
  set(EXTERNAL_BUILD_PREFIX ${base}/Build/${EXTERNAL_PLATFORM_NAME})
  set(EXTERNAL_STAMP_PREFIX ${base}/Stamp/${EXTERNAL_PLATFORM_NAME})
  set(EXTERNAL_TMP_PREFIX ${base}/tmp/${EXTERNAL_PLATFORM_NAME})
endif()
