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
# Eigen fetch
#
macro(fetch_eigen)
  ExternalProject_Add(
    eigen-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/eigen
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/eigen
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/eigen
    GIT_REPOSITORY ${EXTERNAL_REPO_EIGEN}
    GIT_TAG ${EXTERNAL_VERSION_EIGEN}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()


#
# EIGEN compile
#
macro(compile_eigen)
  set(proj eigen-host)
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_EIGEN}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/eigen
    DOWNLOAD_COMMAND ""
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
    DEPENDS eigen-fetch
    CMAKE_CACHE_ARGS
      ${EXTERNAL_CMAKE_COMMON_CACHE_ARGS}
    CMAKE_ARGS
      ${EXTERNAL_CMAKE_COMMON_ARGS}
      -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_EIGEN}
      -DBUILD_TESTING:BOOL=OFF
      -DEIGEN_BUILD_DOC:BOOL=OFF
      # Eigen calls export(PACKAGE Eigen3) (policy CMP0090 OLD), which registers this build
      # tree in ~/.cmake/packages. Other itom build directories would then find Eigen there.
      -DCMAKE_EXPORT_NO_PACKAGE_REGISTRY:BOOL=ON
  )

  external_add_cleanup_step(${proj})
  force_build(${proj})
endmacro()
