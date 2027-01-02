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
# VTK fetch
#
macro(fetch_vtk)
  ExternalProject_Add(
    vtk-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/vtk
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/vtk
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/vtk
    GIT_REPOSITORY ${EXTERNAL_REPO_VTK}
    GIT_TAG v${EXTERNAL_VERSION_VTK}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()


#
# VTK compile
#
macro(compile_vtk)
  set(proj vtk-host)
  #get_try_run_results_file(${proj})
  #message(STATUS "try_run_results_file: ${try_run_results_file}")
  set(_vtk_args
    ${EXTERNAL_CMAKE_COMMON_ARGS}
    -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_VTK}
    #-DBUILD_SHARED_LIBS:BOOL=OFF
    -DBUILD_SHARED_LIBS:BOOL=ON
    -DBUILD_TESTING:BOOL=OFF
    #-DVTK_USE_CUDA:BOOL=ON
    # VTK 9 module system: GUISupportQt (QVTKOpenGLNativeWidget) is needed by
    # itom's vtk3dVisualizer and PCL's visualization with Qt.
    -DVTK_QT_VERSION:STRING=6
    -DVTK_GROUP_ENABLE_Qt:STRING=YES
    # Qt Quick integration is not used by itom (and Qt Quick may not be built)
    -DVTK_MODULE_ENABLE_VTK_GUISupportQtQuick:STRING=NO
    ${VTK_MODULE_DEFAULTS}
    #-C ${try_run_results_file}
  )
  # Linux: the RUNPATH of VTK is only $ORIGIN, so its Qt modules (e.g. GUISupportQt) would
  # only find the Qt of the externals with LD_LIBRARY_PATH. With the directories of the
  # linked libraries, the step 'relocate' makes them relative ($ORIGIN/../../qt-<ver>/lib).
  if(UNIX AND NOT APPLE)
    list(APPEND _vtk_args -DCMAKE_INSTALL_RPATH_USE_LINK_PATH:BOOL=ON)
  endif()
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_VTK}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/vtk
    DOWNLOAD_COMMAND ""
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
    DEPENDS ${EXTERNAL_DEPENDEDCY_VTK}
    CMAKE_CACHE_ARGS
      # list valued: must go through the cache args to survive the ';'
      -DCMAKE_PREFIX_PATH:STRING=${CMAKE_PREFIX_PATH}
      ${EXTERNAL_CMAKE_COMMON_CACHE_ARGS}
    CMAKE_ARGS
      ${_vtk_args}
    #INSTALL_COMMAND make install
  )
  # Windows: Debug libraries for Debug builds of itom (e.g. vtk3dVisualizer)
  external_add_debug_steps(${proj} ${EXTERNAL_SOURCE_PREFIX}/vtk ${_vtk_args})
  if(EXTERNAL_BUILD_DEBUG_LIBS)
    external_add_cleanup_step(${proj} install-debug)
  else()
    external_add_cleanup_step(${proj})
  endif()
  add_to_env(${EXTERNAL_INSTALL_NAME_VTK}/lib)
  force_build(${proj})
  unset(_vtk_args)
endmacro()
