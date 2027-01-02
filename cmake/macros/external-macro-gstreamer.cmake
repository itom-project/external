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

# https://github.com/smfrpc/smf/blob/master/CMakeLists.txt.in
# GStreamer is only built on Linux/macOS, where OpenCV uses it as video backend.
# On Windows, OpenCV is built without GStreamer (videoio uses Media Foundation and
# DirectShow), see external_setup.cmake and external-macro-opencv.cmake.
#
# Gstreamer fetch
#
macro(fetch_gstreamer)
  ExternalProject_Add(
    gstreamer-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/gstreamer
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/gstreamer
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/gstreamer
    GIT_REPOSITORY ${EXTERNAL_REPO_GSTREAMER}
    GIT_TAG ${EXTERNAL_VERSION_GSTREAMER}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()

#
# Gstreamer compile
#
macro(compile_gstreamer)
  set(proj gstreamer-host)

  if(WIN32)
    message(FATAL_ERROR "GStreamer is not built on Windows (OpenCV uses Media Foundation / DirectShow there).")
  endif()

  find_program(Meson_EXECUTABLE meson)
  if(NOT Meson_EXECUTABLE)
    message(FATAL_ERROR "GStreamer: 'meson' is required to build GStreamer (e.g. 'pip install meson'). "
      "Alternatively install GStreamer from your package manager or disable it with -DEXTERNAL_WITH_GSTREAMER=OFF.")
  endif()

  find_program(Ninja_EXECUTABLE ninja)
  if(NOT Ninja_EXECUTABLE)
    message(FATAL_ERROR "GStreamer: 'ninja' is required to build GStreamer (e.g. 'apt install ninja-build'). "
      "Alternatively install GStreamer from your package manager or disable it with -DEXTERNAL_WITH_GSTREAMER=OFF.")
  endif()

  # Minimal GStreamer for OpenCV: core, gst-plugins-base (app, video, audio, pbutils,
  # riff libraries) and the plugins needed for decoding, conversion and streaming.
  # auto_features=disabled switches off every optional plugin; otherwise meson builds
  # old copies of cairo, pango, harfbuzz, ogg, vorbis, opus, lame, libdv, libxml2, orc...
  # as fallback subprojects, which do not compile with GCC >= 15 (C23 default).
  # --wrap-mode=nodownload: never download such fallbacks; glib, gobject and zlib
  # come from the system (libglib2.0-dev, zlib1g-dev).
  set(GSTREAMER_ARGS
    --buildtype=release
    --wrap-mode=nodownload
    -Dauto_features=disabled
    -Dbase=enabled
    -Dgood=enabled
    -Dugly=disabled
    -Dbad=disabled
    -Dlibav=disabled
    -Dpython=disabled
    -Dlibnice=disabled
    -Ddevtools=disabled
    -Dges=disabled
    -Drtsp_server=disabled
    -Domx=disabled
    -Dvaapi=disabled
    -Dsharp=disabled
    -Drs=disabled
    -Dgst-examples=disabled
    -Dtls=disabled
    -Dqt5=disabled
    -Dtools=enabled
    -Dtests=disabled
    -Dexamples=disabled
    -Dintrospection=disabled
    -Dnls=disabled
    -Dorc=disabled
    -Ddoc=disabled
    -Dgst-plugins-base:app=enabled
    -Dgst-plugins-base:audioconvert=enabled
    -Dgst-plugins-base:audioresample=enabled
    -Dgst-plugins-base:encoding=enabled
    -Dgst-plugins-base:gio=enabled
    -Dgst-plugins-base:pbtypes=enabled
    -Dgst-plugins-base:playback=enabled
    -Dgst-plugins-base:rawparse=enabled
    -Dgst-plugins-base:tcp=enabled
    -Dgst-plugins-base:typefind=enabled
    -Dgst-plugins-base:videoconvertscale=enabled
    -Dgst-plugins-base:videorate=enabled
    -Dgst-plugins-base:videotestsrc=enabled
    -Dgst-plugins-base:volume=enabled
    -Dgst-plugins-good:autodetect=enabled
    -Dgst-plugins-good:avi=enabled
    -Dgst-plugins-good:isomp4=enabled
    -Dgst-plugins-good:matroska=enabled
    -Dgst-plugins-good:multifile=enabled
    -Dgst-plugins-good:rtp=enabled
    -Dgst-plugins-good:rtpmanager=enabled
    -Dgst-plugins-good:udp=enabled
    -Dgst-plugins-good:videofilter=enabled
    -Dgst-plugins-good:y4m=enabled
  )
  # Video4Linux2 (cameras) only exists on Linux
  if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    list(APPEND GSTREAMER_ARGS -Dgst-plugins-good:v4l2=enabled)
  endif()

  # Dependencies (GLib, zlib) come from the system via pkg-config. Install directly
  # into the prefix with a plain lib/ directory, so that lib/pkgconfig is found by
  # OpenCV.
  # macOS: universal in one build, only the GLib of glib-host (see external_setup.cmake)
  set(GSTREAMER_ENV "")
  set(GSTREAMER_DEPENDS gstreamer-fetch)
  if(APPLE)
    set(GSTREAMER_ENV ${EXTERNAL_MACOS_UNIVERSAL_FLAGS_ENV})
  elseif(UNIX)
    # Linux: meson removes its own rpaths at installation, so the libraries, plugins and
    # programs of GStreamer would find its libraries only with LD_LIBRARY_PATH (or take
    # the GStreamer of the system). Rpaths of LDFLAGS are kept; the step 'relocate' makes
    # them relative ($ORIGIN, $ORIGIN/..).
    set(GSTREAMER_ENV ${CMAKE_COMMAND} -E env
      "LDFLAGS=-Wl,-rpath,${EXTERNAL_INSTALL_DIR_GSTREAMER}/lib")
  endif()
  if(TARGET glib-host OR APPLE)
    # no system GLib: use glib-host
    if(TARGET glib-host)
      list(APPEND GSTREAMER_DEPENDS glib-host)
    endif()
    if(NOT GSTREAMER_ENV)
      set(GSTREAMER_ENV ${CMAKE_COMMAND} -E env)
    endif()
    list(APPEND GSTREAMER_ENV
      --modify "PKG_CONFIG_PATH=path_list_prepend:${EXTERNAL_INSTALL_DIR_GLIB}/lib/pkgconfig"
      --modify "PATH=path_list_prepend:${EXTERNAL_INSTALL_DIR_GLIB}/bin"
      --
    )
  endif()
  list(APPEND GSTREAMER_ARGS
    --prefix=${EXTERNAL_INSTALL_DIR_GSTREAMER}
    --libdir=lib)

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_GSTREAMER}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/gstreamer
    DOWNLOAD_COMMAND ""
    DEPENDS ${GSTREAMER_DEPENDS}
    CONFIGURE_COMMAND
      ${GSTREAMER_ENV} ${Meson_EXECUTABLE} setup ${EXTERNAL_BUILD_PREFIX}/${proj} ${EXTERNAL_SOURCE_PREFIX}/gstreamer ${GSTREAMER_ARGS}
    BUILD_COMMAND
      ${GSTREAMER_ENV} ${Meson_EXECUTABLE} compile -C ${EXTERNAL_BUILD_PREFIX}/${proj} -j ${EXTERNAL_PARALLEL_JOBS}
    INSTALL_COMMAND
      ${GSTREAMER_ENV} ${Meson_EXECUTABLE} install -C ${EXTERNAL_BUILD_PREFIX}/${proj}
    )

  external_add_cleanup_step(${proj})
  add_to_env(${EXTERNAL_INSTALL_NAME_GSTREAMER}/lib)

endmacro()

# ${GSTREAMER_ARGS} --prefix=${EXTERNAL_INSTALL_DIR_GSTREAMER} ${EXTERNAL_BUILD_PREFIX}/${proj} ${EXTERNAL_SOURCE_PREFIX}/gstreamer
#env CC=@CMAKE_C_COMPILER@ ${Meson_EXECUTABLE} ${dpdk_args} --prefix=${EXTERNAL_INSTALL_DIR_GSTREAMER} ${EXTERNAL_BUILD_PREFIX}/${proj}  ${EXTERNAL_SOURCE_PREFIX}/gstreamer
#    BUILD_COMMAND
#      ${Ninja_EXECUTABLE} -C ${EXTERNAL_BUILD_PREFIX}/${proj}
#    INSTALL_COMMAND
#      ${Ninja_EXECUTABLE} -C ${EXTERNAL_BUILD_PREFIX}/${proj} install)
