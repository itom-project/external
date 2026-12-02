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

#https://www.emva.org/standards-technology/genicam/genicam-downloads-archive%20/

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

  set(GENICAM_VERSION_TAG V3_4_2)

  # This project only supports x64 builds (see the hard guard in external_setup.cmake),
  # so the archive name only needs to be resolved per-OS, not per-architecture.
  # Archive names as actually shipped in the GenICam_Package zip's "Reference Implementation" folder:
  #   Linux64_x64_gcc48-{Runtime,SDK}.tgz
  #   Mac64_Universal_clang140-{Runtime,SDK}.tgz
  #   Win64_x64_VC141-Release-{Runtime,SDK}.zip
  if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    set(GENICAM_ARCHIVE_TAG Linux64_x64_gcc48)
    set(GENICAM_ARCHIVE_EXT tgz)
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
    set(GENICAM_ARCHIVE_TAG Mac64_Universal_clang140)
    set(GENICAM_ARCHIVE_EXT tgz)
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Windows")
    set(GENICAM_ARCHIVE_TAG Win64_x64_VC141-Release)
    set(GENICAM_ARCHIVE_EXT zip)
  else()
    message(FATAL_ERROR "GenICam: unsupported CMAKE_SYSTEM_NAME '${CMAKE_SYSTEM_NAME}'")
  endif()

  set(GENICAM_NAME_PREFIX GenICam_${GENICAM_VERSION_TAG}-${GENICAM_ARCHIVE_TAG})
  set(GENICAM_RUNTIME_ARCHIVE ${GENICAM_NAME_PREFIX}-Runtime.${GENICAM_ARCHIVE_EXT})
  set(GENICAM_SDK_ARCHIVE ${GENICAM_NAME_PREFIX}-SDK.${GENICAM_ARCHIVE_EXT})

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
    INSTALL_COMMAND ${CMAKE_COMMAND} -E tar xf "${EXTERNAL_SOURCE_PREFIX}/genicam/Reference Implementation/${GENICAM_RUNTIME_ARCHIVE}"
    COMMAND ${CMAKE_COMMAND} -E tar xf "${EXTERNAL_SOURCE_PREFIX}/genicam/Reference Implementation/${GENICAM_SDK_ARCHIVE}"
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${EXTERNAL_BUILD_PREFIX}/genicam-host/ ${EXTERNAL_INSTALL_DIR_GENICAM}
  )
  #add_to_env(${EXTERNAL_INSTALL_NAME_GENICAM}/lib)
  #force_build(${proj})

  external_add_cleanup_step(${proj})
endmacro()