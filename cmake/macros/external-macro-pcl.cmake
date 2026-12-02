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
    GIT_REPOSITORY ${EXTERNAL_REPO_PCL}
    GIT_TAG pcl-${EXTERNAL_VERSION_PCL}
    GIT_SHALLOW TRUE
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
  ExternalProject_Add(
    ${proj}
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
    CMAKE_ARGS
      ${EXTERNAL_CMAKE_COMMON_ARGS}
      -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_PREFIX}/${proj}
      #-DBUILD_SHARED_LIBS:BOOL=OFF
      -DBUILD_SHARED_LIBS:BOOL=ON
      #-DPCL_SHARED_LIBS:BOOL=OFF
      -DPCL_SHARED_LIBS:BOOL=ON
      #-DVTK_DIR=${EXTERNAL_INSTALL_PREFIX}/vtk-host/
      -DFLANN_ROOT=${EXTERNAL_INSTALL_PREFIX}/flann-host
      #-DFLANN_INCLUDE_DIR=${EXTERNAL_INSTALL_PREFIX}/flann-host/include
      #-DFLANN_LIBRARY=${EXTERNAL_INSTALL_PREFIX}/flann-host/lib/libflann_cpp_s.a
      -DBOOST_ROOT=${EXTERNAL_INSTALL_PREFIX}/boost-host
      -DBoost_ROOT=${EXTERNAL_INSTALL_PREFIX}/boost-host
      -DPCL_BUILD_WITH_BOOST_DYNAMIC_LINKING_WIN32:BOOL=ON
      -DVTK_ROOT=${EXTERNAL_INSTALL_PREFIX}/vtk-host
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
      #-DPCAP_INCLUDE_DIR:PATH=${EXTERNAL_INSTALL_PREFIX}/pcap-host/include
      #-DPCAP_LIBRARY:PATH=${EXTERNAL_INSTALL_PREFIX}/pcap-host/lib
      # glew-host is not built; qhull is found via QHULL_ROOT / CMAKE_PREFIX_PATH
      -DQHULL_ROOT:PATH=${EXTERNAL_INSTALL_PREFIX}/qhull-host
      -DWITH_QT:STRING=QT6
      #-C ${try_run_results_file}
  )
  # Windows (FLANN built with MSYS2/MinGW): flann/util/serialization.h
  # unconditionally includes <lz4.h>, but FLANN's install does not ship the lz4
  # headers, and the MSYS2 ones are not on PCL's MSVC include path. Copy
  # lz4.h / lz4hc.h from the MSYS2 mingw64 prefix into FLANN's include directory
  # before PCL is configured. This is done here (and not in compile_flann()),
  # because compile_flann() is skipped when FLANN is already installed. Only the
  # declarations are needed: PCL never instantiates FLANN's lz4 based
  # serialization, so nothing links against the MinGW lz4 library.
  if(WIN32)
    set(PCL_LZ4_INCLUDE_DIR "C:/msys64/mingw64/include" CACHE PATH
      "Directory with lz4.h / lz4hc.h, copied into FLANN's include directory for PCL (Windows)")
    if(EXISTS "${PCL_LZ4_INCLUDE_DIR}/lz4.h")
      ExternalProject_Add_Step(${proj} copy-flann-lz4-headers
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
          ${PCL_LZ4_INCLUDE_DIR}/lz4.h
          ${PCL_LZ4_INCLUDE_DIR}/lz4hc.h
          ${EXTERNAL_INSTALL_PREFIX}/flann-host/include
        DEPENDEES patch
        DEPENDERS configure
      )
    else()
      message(WARNING "PCL: lz4.h not found in PCL_LZ4_INCLUDE_DIR (${PCL_LZ4_INCLUDE_DIR}); "
        "PCL will fail to compile against FLANN's headers.")
    endif()
  endif()

  add_to_env(${proj}/lib)
  force_build(${proj})
endmacro()