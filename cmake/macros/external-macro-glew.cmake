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
# GLEW fetch
#
macro(fetch_glew)
    ExternalProject_Add(
        glew-fetch
        SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/glew
        BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/glew
        INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/glew
        URL ${EXTERNAL_REPO_GLEW}
        URL_MD5 ""
        DOWNLOAD_EXTRACT_TIMESTAMP ON
        CONFIGURE_COMMAND ""
        BUILD_COMMAND ""
        INSTALL_COMMAND ""
    )
endmacro()


#
# GLEW compile
#
# GLEW's CMake project lives in build/cmake of the release archive. It builds the
# shared library (Windows: bin/glew32.dll + lib/glew32.lib, as expected by itom's
# FindGLEW.cmake) and the static library glew32s.
#
macro(compile_glew)
  set(proj glew-host)

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_GLEW}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/glew
    SOURCE_SUBDIR build/cmake
    DOWNLOAD_COMMAND ""
    DEPENDS glew-fetch
    CMAKE_CACHE_ARGS
      ${EXTERNAL_CMAKE_COMMON_CACHE_ARGS}
    CMAKE_ARGS
      ${EXTERNAL_CMAKE_COMMON_ARGS}
      -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_GLEW}
      -DBUILD_UTILS:BOOL=OFF
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
  )
  external_add_cleanup_step(${proj})
  add_to_env(${EXTERNAL_INSTALL_NAME_GLEW}/lib)
  force_build(${proj})
endmacro()
