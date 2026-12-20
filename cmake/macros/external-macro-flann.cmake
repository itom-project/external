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

#
# FLANN fetch
#
macro(fetch_flann)
  ExternalProject_Add(
    flann-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/flann
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/flann
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/flann
    GIT_REPOSITORY ${EXTERNAL_REPO_FLANN}
    GIT_TAG ${EXTERNAL_VERSION_FLANN}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()


#
# FLANN compile
#

macro(compile_flann)
  set(proj flann-host)

  # FLANN requires lz4 (pkg_check_modules(LZ4 REQUIRED liblz4)).
  # Windows: FLANN is built with MSVC like the other externals (same generator
  # as this project). lz4 is taken from vcpkg (MSVC ABI, see vcpkg.json): its
  # pkgconf is used as pkg-config and vcpkg's install tree is searched for
  # liblz4.pc via CMAKE_PREFIX_PATH.
  # Linux/macOS: lz4 comes from the system package manager.
  set(FLANN_DEPENDS flann-fetch)
  set(FLANN_PLATFORM_ARGS "")
  if( WIN32 )
    list(APPEND FLANN_DEPENDS vcpkg-host)
    list(APPEND FLANN_PLATFORM_ARGS
      -DPKG_CONFIG_EXECUTABLE:FILEPATH=${VCPKG_PKGCONF_EXECUTABLE}
      -DCMAKE_PREFIX_PATH:PATH=${VCPKG_INSTALLED_DIR}
      -DPKG_CONFIG_USE_CMAKE_PREFIX_PATH:BOOL=ON
    )
  endif()

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_FLANN}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/flann
    DOWNLOAD_COMMAND ""
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
    DEPENDS ${FLANN_DEPENDS}
    CMAKE_ARGS
      ${EXTERNAL_CMAKE_COMMON_ARGS}
      -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_FLANN}
      -DBUILD_C_BINDINGS:BOOL=OFF
      -DBUILD_TESTS:BOOL=OFF
      -DBUILD_DOC:BOOL=OFF
      -DBUILD_SHARED_LIBS:BOOL=ON
      -DBUILD_EXAMPLES:BOOL=OFF
      -DBUILD_PYTHON_BINDINGS:BOOL=OFF
      -DBUILD_MATLAB_BINDINGS:BOOL=OFF
      ${FLANN_PLATFORM_ARGS}
  )

  if( WIN32 )
    # flann/util/serialization.h unconditionally includes <lz4.h>, but FLANN's
    # install does not ship the lz4 headers, and flann_cpp.dll needs lz4.dll at
    # runtime. Copy both from vcpkg into FLANN's install tree, so that it is
    # self-contained for its consumers (PCL, itom).
    ExternalProject_Add_Step(${proj} copy-lz4
      COMMAND ${CMAKE_COMMAND} -E copy_if_different
        ${VCPKG_INSTALLED_DIR}/include/lz4.h
        ${VCPKG_INSTALLED_DIR}/include/lz4hc.h
        ${EXTERNAL_INSTALL_DIR_FLANN}/include
      COMMAND ${CMAKE_COMMAND} -E copy_if_different
        ${VCPKG_INSTALLED_DIR}/bin/lz4.dll
        ${EXTERNAL_INSTALL_DIR_FLANN}/bin
      DEPENDEES install
    )
  elseif( APPLE )
    # macOS: lz4 comes from Homebrew (/opt/homebrew/include), which Apple Clang does not
    # search by default. PCL and itom include FLANN's headers, which include <lz4.h>:
    # copy the headers into FLANN's install tree, as on Windows. The library itself
    # stays in Homebrew (libflann_cpp references it there).
    find_path(EXTERNAL_LZ4_INCLUDE_DIR lz4.h
      HINTS /opt/homebrew/opt/lz4/include /usr/local/opt/lz4/include
            /opt/homebrew/include /usr/local/include)
    if(NOT EXTERNAL_LZ4_INCLUDE_DIR)
      message(FATAL_ERROR "FLANN: lz4.h not found (brew install lz4).")
    endif()
    ExternalProject_Add_Step(${proj} copy-lz4
      COMMAND ${CMAKE_COMMAND} -E copy_if_different
        ${EXTERNAL_LZ4_INCLUDE_DIR}/lz4.h
        ${EXTERNAL_LZ4_INCLUDE_DIR}/lz4hc.h
        ${EXTERNAL_INSTALL_DIR_FLANN}/include
      DEPENDEES install
    )
  endif()

  if(WIN32 OR APPLE)
    external_add_cleanup_step(${proj} copy-lz4)
  else()
    external_add_cleanup_step(${proj})
  endif()
  add_to_env(${EXTERNAL_INSTALL_NAME_FLANN}/lib)
  force_build(${proj})
endmacro()
