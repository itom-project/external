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

# xz / liblzma (0BSD), macOS only: the lzma module of Python. Linux uses the liblzma of
# the system, Windows the one of the CPython build. Only the library is built, not the
# tools. Its CMake checks select CRC instructions per architecture (CLMUL on x86_64,
# the CRC32 instructions on arm64), therefore it is built per architecture and merged
# (external_add_macos_arch_steps).

macro(fetch_xz)
  ExternalProject_Add(
    xz-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/xz
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/xz
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/xz
    GIT_REPOSITORY ${EXTERNAL_REPO_XZ}
    GIT_TAG v${EXTERNAL_VERSION_XZ}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()

macro(compile_xz)
  set(proj xz-host)
  set(_xz_args
    ${EXTERNAL_CMAKE_COMMON_ARGS}
    -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_XZ}
    -DCMAKE_INSTALL_LIBDIR:PATH=lib
    # absolute install name (default: @rpath/...), like the other externals: Python and
    # FLANN have no rpath to it. external_export makes it relative (@rpath, @loader_path).
    -DCMAKE_INSTALL_NAME_DIR:PATH=${EXTERNAL_INSTALL_DIR_XZ}/lib
    -DBUILD_SHARED_LIBS:BOOL=ON
    -DBUILD_TESTING:BOOL=OFF
    -DXZ_NLS:BOOL=OFF
    -DXZ_DOC:BOOL=OFF
    -DXZ_TOOL_XZ:BOOL=OFF
    -DXZ_TOOL_XZDEC:BOOL=OFF
    -DXZ_TOOL_LZMADEC:BOOL=OFF
    -DXZ_TOOL_LZMAINFO:BOOL=OFF
    -DXZ_TOOL_SCRIPTS:BOOL=OFF
  )
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_XZ}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/xz
    DOWNLOAD_COMMAND ""
    DEPENDS xz-fetch
    CMAKE_CACHE_ARGS
      ${EXTERNAL_CMAKE_PRIMARY_ARCH_CACHE_ARGS}
    CMAKE_ARGS
      ${_xz_args}
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
  )
  external_add_macos_arch_steps(${proj}
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/xz
    CMAKE_ARGS ${_xz_args})
  external_add_cleanup_step(${proj} ${EXTERNAL_MACOS_ARCH_STEPS})
  add_to_env(${EXTERNAL_INSTALL_NAME_XZ}/lib)
  force_build(${proj})
  unset(_xz_args)
endmacro()
