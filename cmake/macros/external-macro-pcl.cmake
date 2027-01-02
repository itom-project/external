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

#https://pointclouds.org/documentation/tutorials/compiling_pcl_dependencies_windows.html

#
# PCL fetch
#
macro(fetch_pcl)
  ExternalProject_Add(
    pcl-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/pcl
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/pcl
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/pcl
    GIT_REPOSITORY ${EXTERNAL_REPO_PCL}
    GIT_TAG pcl-${EXTERNAL_VERSION_PCL}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
    PATCH_COMMAND ""
    #  ${CMAKE_COMMAND} -E copy_if_different ${CMAKE_SOURCE_DIR}/cmake/patches/FindGlew.cmake ${EXTERNAL_SOURCE_PREFIX}/pcl/cmake/Modules/FindGLEW.cmake
  )
endmacro()


#
# PCL compile
#
macro(compile_pcl)
  set(proj pcl-host)
  get_try_run_results_file(${proj})
  # macOS: Apple Clang has no OpenMP. If find_package(OpenMP) fails, PCL falls back to
  # the flags of Homebrew's libomp ($(brew --prefix libomp)), even if libomp is not
  # installed, and the build fails ('omp.h' file not found). Without the fallback, PCL
  # is built without OpenMP and does not depend on Homebrew's libomp at runtime.
  set(PCL_PLATFORM_ARGS "")
  # Universal build (EXTERNAL_CMAKE_COMMON_CACHE_ARGS): no -march=native, the binaries
  # must run on every Mac of both architectures.
  if(APPLE)
    list(APPEND PCL_PLATFORM_ARGS -DUSE_HOMEBREW_FALLBACK:BOOL=OFF
      -DPCL_ENABLE_MARCHNATIVE:BOOL=OFF)
  endif()
  set(_pcl_args
    ${EXTERNAL_CMAKE_COMMON_ARGS}
    -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_PCL}
    #-DBUILD_SHARED_LIBS:BOOL=OFF
    -DBUILD_SHARED_LIBS:BOOL=ON
    #-DPCL_SHARED_LIBS:BOOL=OFF
    -DPCL_SHARED_LIBS:BOOL=ON
    #-DVTK_DIR=${EXTERNAL_INSTALL_DIR_VTK}/
    -DFLANN_ROOT=${EXTERNAL_INSTALL_DIR_FLANN}
    #-DFLANN_INCLUDE_DIR=${EXTERNAL_INSTALL_DIR_FLANN}/include
    #-DFLANN_LIBRARY=${EXTERNAL_INSTALL_DIR_FLANN}/lib/libflann_cpp_s.a
    -DBOOST_ROOT=${EXTERNAL_INSTALL_DIR_BOOST}
    -DBoost_ROOT=${EXTERNAL_INSTALL_DIR_BOOST}
    -DPCL_BUILD_WITH_BOOST_DYNAMIC_LINKING_WIN32:BOOL=ON
    -DVTK_ROOT=${EXTERNAL_INSTALL_DIR_VTK}
    -DWITH_CUDA:BOOL=OFF
    # outofcore unconditionally links Boost::system, which no longer exists
    # as a buildable/linkable Boost component (boost::system is header-only
    # since Boost 1.69); itom has no use for out-of-core octree storage.
    -DBUILD_outofcore:BOOL=OFF
    -DWITH_PCAP:BOOL=OFF
    -DWITH_OPENGL:BOOL=ON
    -DWITH_OPENMP:BOOL=ON
    -DWITH_OPENNI:BOOL=OFF
    -DWITH_OPENNI2:BOOL=OFF
    #-DPCAP_INCLUDE_DIR:PATH=${EXTERNAL_INSTALL_DIR_PCAP}/include
    #-DPCAP_LIBRARY:PATH=${EXTERNAL_INSTALL_DIR_PCAP}/lib
    # glew-host is not built; qhull is found via QHULL_ROOT / CMAKE_PREFIX_PATH
    -DQHULL_ROOT:PATH=${EXTERNAL_INSTALL_DIR_QHULL}
    -DWITH_QT:STRING=QT6
    ${PCL_PLATFORM_ARGS}
    #-C ${try_run_results_file}
  )
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_PCL}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/pcl
    DOWNLOAD_COMMAND ""
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
    DEPENDS ${EXTERNAL_DEPENDEDCY_PCL}
    CMAKE_CACHE_ARGS
      # list valued: must go through the cache args to survive the ';'.
      # Contains the install trees of eigen, flann, boost, qhull, vtk and qt.
      -DCMAKE_PREFIX_PATH:STRING=${CMAKE_PREFIX_PATH}
      ${EXTERNAL_CMAKE_COMMON_CACHE_ARGS}
    CMAKE_ARGS
      ${_pcl_args}
  )
  # Note (Windows): the lz4 headers that FLANN's headers include are copied
  # into FLANN's install tree by compile_flann().

  # Windows: Debug libraries for Debug builds of itom (e.g. vtk3dVisualizer)
  external_add_debug_steps(${proj} ${EXTERNAL_SOURCE_PREFIX}/pcl ${_pcl_args})
  if(EXTERNAL_BUILD_DEBUG_LIBS)
    external_add_cleanup_step(${proj} install-debug)
  else()
    external_add_cleanup_step(${proj})
  endif()
  add_to_env(${EXTERNAL_INSTALL_NAME_PCL}/lib)
  force_build(${proj})
  unset(_pcl_args)
endmacro()
