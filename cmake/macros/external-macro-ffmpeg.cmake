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
  # Required system packages (Ubuntu): nasm or yasm; with EXTERNAL_FFMPEG_LICENSE GPL also
  # libx264-dev, libx265-dev, libnuma-dev.
  #
  # License (EXTERNAL_FFMPEG_LICENSE, see external_setup.cmake): FFmpeg is built under the
  # LGPL by default (Linux and macOS), only as shared libraries, since the externals are
  # distributed (EXTERNAL_EXPORT, packages that bundle OpenCV with FFmpeg). OpenCV can
  # still read H.264/H.265 videos. Linux with EXTERNAL_FFMPEG_GPL: GPL with the encoders
  # x264 and x265. --enable-nonfree is never used: it would only enable components that
  # itom does not use (e.g. libfdk_aac, CUDA SDK), and such a build must not be
  # distributed at all.
  set(FFMPEG_CONFIGURE_ARGS
    --prefix=${EXTERNAL_INSTALL_DIR_FFMPEG}
    --disable-doc
    --extra-libs=-lpthread
    --extra-libs=-ldl
    --enable-pic
    --enable-shared
    --disable-static
    --disable-avx512)
  if(EXTERNAL_FFMPEG_LICENSE STREQUAL "GPL")
    list(APPEND FFMPEG_CONFIGURE_ARGS --enable-gpl --enable-libx264 --enable-libx265)
  endif()
  # macOS: the encoders of the system (VideoToolbox) remain available; one build per
  # architecture, merged with lipo (assembler code and configure results depend on the
  # architecture).

  # Linux: the libraries and programs of FFmpeg have no RUNPATH, so e.g. libavformat would
  # only find libavcodec with LD_LIBRARY_PATH. The absolute rpath is made relative
  # ($ORIGIN) by the step 'relocate' (external_add_relocate_step).
  if(UNIX AND NOT APPLE)
    list(APPEND FFMPEG_CONFIGURE_ARGS
      --extra-ldflags=-Wl,-rpath,${EXTERNAL_INSTALL_DIR_FFMPEG}/lib)
  endif()

  # deployment target of the build of the primary architecture (the further
  # architectures get it with -arch, see below)
  set(_ffmpeg_primary_args "")
  if(APPLE)
    set(_ffmpeg_primary_args
      --extra-cflags=${EXTERNAL_MACOS_MIN_FLAG} --extra-ldflags=${EXTERNAL_MACOS_MIN_FLAG})
  endif()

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
    CONFIGURE_COMMAND ${EXTERNAL_MACOS_UNIVERSAL_ENV}
      ${EXTERNAL_SOURCE_PREFIX}/ffmpeg/configure ${FFMPEG_CONFIGURE_ARGS} ${_ffmpeg_primary_args}
    BUILD_COMMAND ${EXTERNAL_MACOS_UNIVERSAL_ENV}
      ${EXTERNAL_MAKE_EXECUTABLE} -j${EXTERNAL_PARALLEL_JOBS}
    INSTALL_COMMAND ${EXTERNAL_MAKE_EXECUTABLE} install
    )

  # macOS universal: the further architectures are cross compiled in
  # <build>/ffmpeg-host-<arch>, installed into a staging folder and merged with lipo
  if(APPLE AND EXTERNAL_MACOS_UNIVERSAL)
    foreach(_ffmpeg_arch IN LISTS EXTERNAL_MACOS_SECONDARY_ARCHS)
      set(_ffmpeg_dir ${EXTERNAL_BUILD_PREFIX}/${proj}-${_ffmpeg_arch})
      set(_ffmpeg_stage ${EXTERNAL_BUILD_PREFIX}/${proj}-${_ffmpeg_arch}-stage)
      set(_ffmpeg_cpu ${_ffmpeg_arch})
      if(_ffmpeg_arch STREQUAL "arm64")
        set(_ffmpeg_cpu aarch64)
      endif()
      ExternalProject_Add_Step(${proj} build-${_ffmpeg_arch}
        COMMAND ${CMAKE_COMMAND} -E rm -rf ${_ffmpeg_dir} ${_ffmpeg_stage}
        COMMAND ${CMAKE_COMMAND} -E make_directory ${_ffmpeg_dir}
        COMMAND ${CMAKE_COMMAND} -E chdir ${_ffmpeg_dir} ${EXTERNAL_MACOS_UNIVERSAL_ENV}
          ${EXTERNAL_SOURCE_PREFIX}/ffmpeg/configure ${FFMPEG_CONFIGURE_ARGS}
          --enable-cross-compile --target-os=darwin --arch=${_ffmpeg_cpu}
          "--extra-cflags=-arch ${_ffmpeg_arch} ${EXTERNAL_MACOS_MIN_FLAG}"
          "--extra-ldflags=-arch ${_ffmpeg_arch} ${EXTERNAL_MACOS_MIN_FLAG}"
        COMMAND ${CMAKE_COMMAND} -E chdir ${_ffmpeg_dir} ${EXTERNAL_MACOS_UNIVERSAL_ENV}
          ${EXTERNAL_MAKE_EXECUTABLE} -j${EXTERNAL_PARALLEL_JOBS}
        COMMAND ${CMAKE_COMMAND} -E chdir ${_ffmpeg_dir} ${EXTERNAL_MAKE_EXECUTABLE} install DESTDIR=${_ffmpeg_stage}
        WORKING_DIRECTORY ${EXTERNAL_BUILD_PREFIX}
        COMMENT "Building '${proj}' for ${_ffmpeg_arch}"
        DEPENDEES install
        USES_TERMINAL 1
      )
      external_add_macos_merge_step(${proj} ${_ffmpeg_arch} ${_ffmpeg_stage}
        build-${_ffmpeg_arch})
    endforeach()
    unset(_ffmpeg_arch)
    unset(_ffmpeg_cpu)
    unset(_ffmpeg_dir)
    unset(_ffmpeg_stage)
  endif()

  # an installation with another license (e.g. of an older build with x264, x265 and
  # static libraries) is removed completely before the new one is installed
  ExternalProject_Add_Step(${proj} remove-old-install
    COMMAND ${CMAKE_COMMAND} -E rm -rf ${EXTERNAL_INSTALL_DIR_FFMPEG}
    COMMENT "Removing the old installation of '${proj}'"
    DEPENDEES build
    DEPENDERS install
  )

  external_add_cleanup_step(${proj} ${EXTERNAL_MACOS_ARCH_STEPS})
  add_to_env(${EXTERNAL_INSTALL_NAME_FFMPEG}/lib)
  unset(_ffmpeg_primary_args)

endmacro()
