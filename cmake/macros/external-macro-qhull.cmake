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
# QHULL fetch
#
macro(fetch_qhull)
  ExternalProject_Add(
    qhull-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qhull
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/qhull
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/qhull
    GIT_REPOSITORY ${EXTERNAL_REPO_QHULL}
    GIT_TAG v${EXTERNAL_VERSION_QHULL}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()


#
# QHULL compile
#
macro(compile_qhull)
  set(proj qhull-host)
  # macOS: qhull uses LIB_INSTALL_DIR (default: the relative path "lib") as INSTALL_NAME_DIR,
  # i.e. the install name would be "lib/libqhull_r.8.0.dylib" and all libraries linked
  # against it (e.g. PCL) could not resolve it. An absolute path gives an absolute
  # install name, as for the other externals.
  set(_qhull_lib_install_dir "")
  if(APPLE)
    set(_qhull_lib_install_dir -DLIB_INSTALL_DIR:PATH=${EXTERNAL_INSTALL_DIR_QHULL}/lib)
  endif()
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_QHULL}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qhull
    DOWNLOAD_COMMAND ""
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
    DEPENDS qhull-fetch
    CMAKE_CACHE_ARGS
      ${EXTERNAL_CMAKE_COMMON_CACHE_ARGS}
    CMAKE_ARGS
      ${EXTERNAL_CMAKE_COMMON_ARGS}
      -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_QHULL}
      #-DBUILD_SHARED_LIBS:BOOL=OFF
      -DBUILD_SHARED_LIBS:BOOL=ON
      -DBUILD_EXAMPLES:BOOL=OFF
      -DBUILD_PYTHON_BINDINGS:BOOL=OFF
      -DBUILD_MATLAB_BINDINGS:BOOL=OFF
      ${_qhull_lib_install_dir}
  )
  external_add_cleanup_step(${proj})
  add_to_env(${EXTERNAL_INSTALL_NAME_QHULL}/lib)
  force_build(${proj})
endmacro()
