# - itom software -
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

# lz4 (BSD 2-Clause), macOS only: required by FLANN (and therefore by PCL and itom, which
# include FLANN's headers). Linux uses the lz4 of the system, Windows the one of vcpkg.
# On macOS the library of Homebrew cannot be used: it only exists for one architecture
# and on the computers that download the prebuilt externals it does not exist at all.

macro(fetch_lz4)
  ExternalProject_Add(
    lz4-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/lz4
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/lz4
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/lz4
    GIT_REPOSITORY ${EXTERNAL_REPO_LZ4}
    GIT_TAG v${EXTERNAL_VERSION_LZ4}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()

macro(compile_lz4)
  set(proj lz4-host)
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_LZ4}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/lz4
    SOURCE_SUBDIR build/cmake
    DOWNLOAD_COMMAND ""
    DEPENDS lz4-fetch
    CMAKE_CACHE_ARGS
      ${EXTERNAL_CMAKE_COMMON_CACHE_ARGS}
    CMAKE_ARGS
      ${EXTERNAL_CMAKE_COMMON_ARGS}
      -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_LZ4}
      -DCMAKE_INSTALL_LIBDIR:PATH=lib
      # absolute install name (default: @rpath/...), like the other externals: Python and
      # FLANN have no rpath to it. external_export makes it relative (@rpath, @loader_path).
      -DCMAKE_INSTALL_NAME_DIR:PATH=${EXTERNAL_INSTALL_DIR_LZ4}/lib
      -DBUILD_SHARED_LIBS:BOOL=ON
      -DBUILD_STATIC_LIBS:BOOL=OFF
      -DLZ4_BUILD_CLI:BOOL=OFF
      -DLZ4_BUILD_LEGACY_LZ4C:BOOL=OFF
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
  )
  external_add_cleanup_step(${proj})
  add_to_env(${EXTERNAL_INSTALL_NAME_LZ4}/lib)
  force_build(${proj})
endmacro()
