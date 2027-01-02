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
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/opencv
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/opencv
    GIT_REPOSITORY ${EXTERNAL_REPO_OPENCV}
    GIT_TAG ${EXTERNAL_VERSION_OPENCV}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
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
    -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_OPENCV}
    -DfPIC:BOOL=ON
    # On Windows, OpenCV's own install step otherwise generates a "Windows pack" style
    # OpenCVConfig.cmake at the install root (expecting a <prefix>/x64/vcNN/lib layout for
    # prebuilt multi-compiler SDK zips). That file shadows the real, functional
    # OpenCVConfig.cmake installed under lib/ and makes find_package(OpenCV) report
    # "Found OpenCV Windows Pack but it has no binaries compatible with your configuration."
    # Skipping it leaves only the working lib/OpenCVConfig.cmake in place.
    -DOPENCV_SKIP_CMAKE_ROOT_CONFIG:BOOL=ON
  )

  # VTK (for the viz module): VTK is built by vtk-host or already installed there.
  # Without VTK_DIR, OpenCV does not search the externals' install tree.
  string(REGEX MATCH "^[0-9]+\\.[0-9]+" OPENCV_VTK_MAJOR_MINOR "${EXTERNAL_VERSION_VTK}")
  list(APPEND EXTERNAL_ARGS_OPENCV
    -DVTK_DIR:PATH=${EXTERNAL_INSTALL_DIR_VTK}/lib/cmake/vtk-${OPENCV_VTK_MAJOR_MINOR})

  # Video I/O backends (videoio):
  # - Windows: Media Foundation (MSMF) and DirectShow (DSHOW), both part of Windows.
  #   No FFmpeg and no GStreamer: OPENCV_FFMPEG_SKIP_DOWNLOAD also prevents OpenCV
  #   from downloading its prebuilt opencv_videoio_ffmpeg plugin.
  # - Linux/macOS: FFmpeg (ffmpeg-host) and, optionally, GStreamer (gstreamer-host),
  #   both found via pkg-config.
  if(WIN32)
    # OpenCV 5 installs its CMake config on Windows by default to "." (the install
    # root). With OPENCV_SKIP_CMAKE_ROOT_CONFIG, OpenCVModules.cmake is placed there,
    # but its relative import prefix points one directory above the install prefix,
    # so all library paths are wrong. Install the config like on Linux into
    # lib/cmake/opencv<major>; find_package(OpenCV) finds it below the install prefix.
    string(REGEX MATCH "^[0-9]+" _opencv_major "${EXTERNAL_VERSION_OPENCV}")
    list(APPEND EXTERNAL_ARGS_OPENCV
      -DOPENCV_CONFIG_INSTALL_PATH:PATH=lib/cmake/opencv${_opencv_major})
    list(APPEND EXTERNAL_ARGS_OPENCV
      -DWITH_MSMF:BOOL=ON
      -DWITH_DSHOW:BOOL=ON
      -DWITH_FFMPEG:BOOL=OFF
      -DOPENCV_FFMPEG_SKIP_DOWNLOAD:BOOL=ON
      -DWITH_GSTREAMER:BOOL=OFF)
    set(OPENCV_ENV "")
  else()
    list(APPEND EXTERNAL_ARGS_OPENCV
      -DWITH_FFMPEG:BOOL=ON
      -DWITH_GSTREAMER:BOOL=${EXTERNAL_WITH_GSTREAMER})
    # GLib: gstreamer-1.0.pc requires glib-2.0 and gobject-2.0. If GLib is not a system
    # package (always on macOS), it is built by glib-host and its pkg-config files must be
    # found as well, otherwise OpenCV gets no include directories of GStreamer.
    set(OPENCV_ENV ${CMAKE_COMMAND} -E env)
    if(APPLE)
      # macOS: no pkg-config files of Homebrew, deployment target
      set(OPENCV_ENV ${EXTERNAL_MACOS_UNIVERSAL_ENV})
    endif()
    list(APPEND OPENCV_ENV
      "PKG_CONFIG_PATH=${FFMPEG_ROOT}/lib/pkgconfig:${EXTERNAL_INSTALL_DIR_GSTREAMER}/lib/pkgconfig:${EXTERNAL_INSTALL_DIR_GLIB}/lib/pkgconfig")
  endif()

  # macOS: the CPU optimizations (baseline and dispatched SIMD code) depend on the
  # architecture, so OpenCV is built for the primary architecture here and for the further
  # ones of a universal build by external_add_macos_arch_steps below. Libraries of Homebrew
  # (libpng, libjpeg, libtiff, webp, protobuf, ...) are not used, OpenCV builds its own
  # copies (3rdparty) instead. "|" is turned back into ";" by LIST_SEPARATOR.
  set(OPENCV_PRIMARY_ARGS "")
  if(APPLE)
    external_macos_arch_cache_args(OPENCV_PRIMARY_ARGS ${EXTERNAL_MACOS_PRIMARY_ARCH})
    list(JOIN EXTERNAL_MACOS_IGNORE_PREFIXES "|" _opencv_ignore_prefixes)
    list(APPEND OPENCV_PRIMARY_ARGS "-DCMAKE_IGNORE_PREFIX_PATH:STRING=${_opencv_ignore_prefixes}")
    list(APPEND EXTERNAL_ARGS_OPENCV
      -DCMAKE_OSX_DEPLOYMENT_TARGET:STRING=${EXTERNAL_OSX_DEPLOYMENT_TARGET})
    unset(_opencv_ignore_prefixes)
  endif()

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_OPENCV}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/opencv
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    DOWNLOAD_COMMAND ""
    DEPENDS ${EXTERNAL_DEPENDENCY_OPENCV}
    LIST_SEPARATOR |
    CONFIGURE_COMMAND ${OPENCV_ENV}
                      ${CMAKE_COMMAND} ${EXTERNAL_ARGS_OPENCV} ${OPENCV_PRIMARY_ARGS}
                      ${EXTERNAL_SOURCE_PREFIX}/opencv
    BUILD_COMMAND ${OPENCV_ENV}
                  ${CMAKE_COMMAND} --build ${EXTERNAL_BUILD_PREFIX}/${proj} --config ${EXTERNAL_BUILD_TYPE} --parallel ${EXTERNAL_PARALLEL_JOBS}
    INSTALL_COMMAND ${CMAKE_COMMAND} --install ${EXTERNAL_BUILD_PREFIX}/${proj} --config ${EXTERNAL_BUILD_TYPE}
  )

  # Windows: itom needs OpenCV in Release and in Debug (with MSVC, Debug builds of
  # itom and its plugins must link the Debug libraries of OpenCV, which use the
  # Debug C runtime). OpenCV is configured with a multi-config generator (Visual
  # Studio), so the Debug configuration is built and installed from the same build
  # directory into the same prefix; the Debug libraries have the suffix 'd'
  # (e.g. opencv_core510d.lib) and OpenCVConfig.cmake selects them by configuration.
  if(WIN32 AND NOT EXTERNAL_BUILD_TYPE STREQUAL "Debug")
    ExternalProject_Add_Step(${proj} build-debug
      COMMAND ${OPENCV_ENV}
              ${CMAKE_COMMAND} --build ${EXTERNAL_BUILD_PREFIX}/${proj} --config Debug --parallel ${EXTERNAL_PARALLEL_JOBS}
      DEPENDEES build
      USES_TERMINAL 1
    )
    ExternalProject_Add_Step(${proj} install-debug
      COMMAND ${CMAKE_COMMAND} --install ${EXTERNAL_BUILD_PREFIX}/${proj} --config Debug
      DEPENDEES install build-debug
      USES_TERMINAL 1
    )
  endif()

  external_add_macos_arch_steps(${proj}
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/opencv
    CMAKE_ARGS ${EXTERNAL_ARGS_OPENCV}
    ENV ${OPENCV_ENV})

  if(WIN32)
    external_add_cleanup_step(${proj} install-debug)
  else()
    external_add_cleanup_step(${proj} ${EXTERNAL_MACOS_ARCH_STEPS})
  endif()
  add_to_env(${EXTERNAL_INSTALL_NAME_OPENCV}/lib)
  unset(OPENCV_PRIMARY_ARGS)
endmacro()
