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

# FFmpeg is only built on Linux/macOS, where OpenCV uses it as video backend.
# On Windows, OpenCV is built without FFmpeg (videoio uses Media Foundation and
# DirectShow), see external_setup.cmake and external-macro-opencv.cmake.

#https://github.com/Kitware/fletch/blob/master/CMake/External_FFmpeg.cmake
#https://github.com/m-ab-s/media-autobuild_suite

#
# ffmpeg fetch
#
macro(fetch_ffmpeg)
  ExternalProject_Add(
    ffmpeg-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/ffmpeg
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/ffmpeg
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/ffmpeg
    GIT_REPOSITORY ${EXTERNAL_REPO_FFMPEG}
    GIT_TAG n${EXTERNAL_VERSION_FFMPEG}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND "")
endmacro()

#
# FFmpeg compile
#
macro(compile_ffmpeg)
  set(proj ffmpeg-host)

  if(WIN32)
    message(FATAL_ERROR "FFmpeg is not built on Windows (OpenCV uses Media Foundation / DirectShow there).")
  endif()

  # Out-of-tree autotools build in ${EXTERNAL_BUILD_PREFIX}/${proj}.
  # Required system packages (Ubuntu): nasm or yasm, libx264-dev, libx265-dev, libnuma-dev
  set(FFMPEG_CONFIGURE_ARGS
    --prefix=${EXTERNAL_INSTALL_DIR_FFMPEG}
    --disable-doc
    --extra-libs=-lpthread
    --extra-libs=-ldl
    --enable-nonfree
    --enable-pic
    --enable-shared
    --enable-static
    --enable-gpl
    --enable-libx264
    --enable-libx265
    --disable-avx512)

  if(EXTERNAL_BUILD_TYPE STREQUAL "Debug")
    list(APPEND FFMPEG_CONFIGURE_ARGS
      --disable-optimizations
      --extra-cflags=-g3
      --extra-cflags=-fno-omit-frame-pointer
      --extra-cflags=-fno-inline
      --enable-debug=3
      --disable-stripping)
  endif()

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_FFMPEG}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/ffmpeg
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    DOWNLOAD_COMMAND ""
    DEPENDS ffmpeg-fetch
    CONFIGURE_COMMAND ${EXTERNAL_SOURCE_PREFIX}/ffmpeg/configure ${FFMPEG_CONFIGURE_ARGS}
    BUILD_COMMAND ${EXTERNAL_MAKE_EXECUTABLE} -j${EXTERNAL_PARALLEL_JOBS}
    INSTALL_COMMAND ${EXTERNAL_MAKE_EXECUTABLE} install
    )

  external_add_cleanup_step(${proj})
  add_to_env(${EXTERNAL_INSTALL_NAME_FFMPEG}/lib)

endmacro()