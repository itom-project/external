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
# OpenCV fetch
#
macro(fetch_opencv)
  ExternalProject_Add(
    opencv-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/opencv
    GIT_REPOSITORY ${EXTERNAL_REPO_OPENCV}
    GIT_TAG ${EXTERNAL_VERSION_OPENCV}
    GIT_SHALLOW TRUE
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()

#
# OpenCV compile
#
macro(compile_opencv)
  set(proj opencv-host)
  #set(CMAKE_MACOSX_RPATH 1)

  if(WIN32)
    set(OPENCV_GSTREAMER_PKGCONFIG_DIR "${EXTERNAL_INSTALL_PREFIX}/gstreamer-host/lib/pkgconfig")
    set(OPENCV_PKG_CONFIG_SEP "$<SEMICOLON>")
  else()
    set(OPENCV_GSTREAMER_PKGCONFIG_DIR "${EXTERNAL_INSTALL_PREFIX}/gstreamer-host/lib/pkgconfig")
    set(OPENCV_PKG_CONFIG_SEP ":")
  endif()

  set(EXTERNAL_ARGS_OPENCV
    -DCMAKE_POLICY_VERSION_MINIMUM:STRING=3.5
    -DBUILD_DOCS:BOOL=OFF
    -DBUILD_EXAMPLES:BOOL=OFF
    -DBUILD_NEW_PYTHON_SUPPORT:BOOL=OFF
    -DBUILD_PACKAGE:BOOL=OFF
    -DCMAKE_CXX_STANDARD:VALUE=17
    #-DBUILD_SHARED_LIBS:BOOL=OFF
    -DBUILD_SHARED_LIBS:BOOL=ON
    -DBUILD_TESTS:BOOL=OFF
    -DBUILD_PERF_TESTS=OFF
    -DBUILD_opencv_apps=OFF
    -DCMAKE_BUILD_TYPE:STRING=${EXTERNAL_BUILD_TYPE}
    -DWITH_FFMPEG:BOOL=ON
    -DWITH_GSTREAMER:BOOL=${EXTERNAL_WITH_GSTREAMER}
    -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_PREFIX}/opencv-host
    -DfPIC:BOOL=ON
    # On Windows, OpenCV's own install step otherwise generates a "Windows pack" style
    # OpenCVConfig.cmake at the install root (expecting a <prefix>/x64/vcNN/lib layout for
    # prebuilt multi-compiler SDK zips). That file shadows the real, functional
    # OpenCVConfig.cmake installed under lib/ and makes find_package(OpenCV) report
    # "Found OpenCV Windows Pack but it has no binaries compatible with your configuration."
    # Skipping it leaves only the working lib/OpenCVConfig.cmake in place.
    -DOPENCV_SKIP_CMAKE_ROOT_CONFIG:BOOL=ON
  )

  ExternalProject_Add(
    ${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/opencv
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    DOWNLOAD_COMMAND ""
    DEPENDS ${EXTERNAL_DEPENDENCY_OPENCV}
    CONFIGURE_COMMAND ${CMAKE_COMMAND} -E env "PKG_CONFIG_PATH=${FFMPEG_ROOT}/lib/pkgconfig${OPENCV_PKG_CONFIG_SEP}${OPENCV_GSTREAMER_PKGCONFIG_DIR}"
                      ${CMAKE_COMMAND} ${EXTERNAL_ARGS_OPENCV} ${EXTERNAL_SOURCE_PREFIX}/opencv
    BUILD_COMMAND ${CMAKE_COMMAND} -E echo OpenCV BUILD Step: COMMAND
                  ${CMAKE_COMMAND} -E env "PKG_CONFIG_PATH=${FFMPEG_ROOT}/lib/pkgconfig${OPENCV_PKG_CONFIG_SEP}${OPENCV_GSTREAMER_PKGCONFIG_DIR}"
                  ${CMAKE_COMMAND} --build ${EXTERNAL_BUILD_PREFIX}/${proj} --config ${EXTERNAL_BUILD_TYPE} --parallel ${EXTERNAL_PARALLEL_JOBS}
    INSTALL_COMMAND ${CMAKE_COMMAND} --install ${EXTERNAL_BUILD_PREFIX}/${proj} --config ${EXTERNAL_BUILD_TYPE}
  )
  add_to_env(${proj}/lib)
endmacro()