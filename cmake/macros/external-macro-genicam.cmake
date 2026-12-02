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

# GenICam (EMVA) - binary packages, no source build
#
# The GenICam package of the EMVA (GenICam_Package_<version>.zip) contains the
# standard documents and the GenApi reference implementation only as prebuilt
# binaries (Runtime + SDK) per platform. The source code of the reference
# implementation is only available to members of the EMVA GenICam working group
# (see "License & Membership" in the package). Therefore the platform specific binary
# packages are used here: they are downloaded and extracted, nothing is compiled.
#
# Downloads:         https://www.emva.org/standards-technology/genicam/genicam-downloads/
# Older releases:    https://www.emva.org/standards-technology/genicam/genicam-downloads-archive%20/
# Versions:          EXTERNAL_VERSION_GENICAM (package), EXTERNAL_VERSION_GENAPI (reference
#                    implementation), see external_versions.cmake

#
# GenICam fetch
#
macro(fetch_genicam)
  ExternalProject_Add(
    genicam-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/genicam
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/genicam
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/genicam
    URL ${EXTERNAL_REPO_GENICAM}
    URL_HASH SHA256=${EXTERNAL_HASH_GENICAM}
    DOWNLOAD_EXTRACT_TIMESTAMP TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()

#
# GenICam compile
#
macro(compile_genicam)
  set(proj genicam-host)

  # Archives in the "Reference Implementation" folder of the package (since GenICam
  # package 2026.07 / GenApi 3.5.x), one sub folder per platform:
  #   <platform>/GenApi-<GenApi version>-<platform>-{Runtime,SDK}.{zip|tar.gz}
  # with <platform> Win64_x64 (zip), Linux64_x64, Linux64_ARM, Mac64_Universal (tar.gz).
  # (The Windows libraries are built with VC142, e.g. GenApi_MD_VC142_v3_5.lib; they are
  # binary compatible with newer MSVC versions.)
  string(TOLOWER "${CMAKE_SYSTEM_PROCESSOR}" _genicam_arch)
  if(CMAKE_SYSTEM_NAME STREQUAL "Windows")
    set(GENICAM_PLATFORM Win64_x64)
    set(GENICAM_ARCHIVE_EXT zip)
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND _genicam_arch MATCHES "^(aarch64|arm64)$")
    set(GENICAM_PLATFORM Linux64_ARM)
    set(GENICAM_ARCHIVE_EXT tar.gz)
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    set(GENICAM_PLATFORM Linux64_x64)
    set(GENICAM_ARCHIVE_EXT tar.gz)
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
    set(GENICAM_PLATFORM Mac64_Universal)
    set(GENICAM_ARCHIVE_EXT tar.gz)
  else()
    message(FATAL_ERROR "GenICam: unsupported CMAKE_SYSTEM_NAME '${CMAKE_SYSTEM_NAME}'")
  endif()

  set(GENICAM_ARCHIVE_DIR "${EXTERNAL_SOURCE_PREFIX}/genicam/Reference Implementation/${GENICAM_PLATFORM}")
  set(GENICAM_NAME_PREFIX GenApi-${EXTERNAL_VERSION_GENAPI}-${GENICAM_PLATFORM})
  set(GENICAM_RUNTIME_ARCHIVE ${GENICAM_NAME_PREFIX}-Runtime.${GENICAM_ARCHIVE_EXT})
  set(GENICAM_SDK_ARCHIVE ${GENICAM_NAME_PREFIX}-SDK.${GENICAM_ARCHIVE_EXT})
  set(GENICAM_EXTRACT_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}/${GENICAM_NAME_PREFIX})

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_GENICAM}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/genicam
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/genicam-host
    DOWNLOAD_COMMAND ""
    DEPENDS genicam-fetch
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    # Extract Runtime and SDK into a clean directory, then copy it to the install dir.
    INSTALL_COMMAND ${CMAKE_COMMAND} -E rm -rf ${GENICAM_EXTRACT_DIR}
    COMMAND ${CMAKE_COMMAND} -E make_directory ${GENICAM_EXTRACT_DIR}
    COMMAND ${CMAKE_COMMAND} -E chdir ${GENICAM_EXTRACT_DIR}
            ${CMAKE_COMMAND} -E tar xf "${GENICAM_ARCHIVE_DIR}/${GENICAM_RUNTIME_ARCHIVE}"
    COMMAND ${CMAKE_COMMAND} -E chdir ${GENICAM_EXTRACT_DIR}
            ${CMAKE_COMMAND} -E tar xf "${GENICAM_ARCHIVE_DIR}/${GENICAM_SDK_ARCHIVE}"
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${GENICAM_EXTRACT_DIR} ${EXTERNAL_INSTALL_DIR_GENICAM}
  )
  #add_to_env(${EXTERNAL_INSTALL_NAME_GENICAM}/lib)
  #force_build(${proj})

  external_add_cleanup_step(${proj})
endmacro()