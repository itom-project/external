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
# winget install --id=mesonbuild.meson  -e
#
# Gstreamer fetch
#
macro(fetch_gstreamer)
  ExternalProject_Add(
    gstreamer-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/gstreamer
    GIT_REPOSITORY ${EXTERNAL_REPO_GSTREAMER}
    GIT_TAG ${EXTERNAL_VERSION_GSTREAMER}
    GIT_SHALLOW TRUE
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

  if( WIN32 )
    #set(GSTREAMER_ARGS
    #--default-library=static
    #--buildtype=release
    #-Dauto_features=disabled
    #-Dgst-full-libraries="app,video"
    #-Dgst-full-plugins="coreelements;udp;rtp"
    #-Dbase=enabled
    #-Dgood=enabled
    #-Dbad=enabled
    #"-Dgst-plugins-base:videoconvertscale=enabled"
    #"-Dgst-plugins-base:app=enabled"
    #"-Dgst-plugins-base:playback=enabled"
    #"-Dgst-plugins-good:rtp=enabled"
    #"-Dgst-plugins-good:udp=enabled"
    #"-Dgst-plugins-base:playback=enabled"
    #)
    set(GSTREAMER_ARGS
    --buildtype=release
    -Dpython=disabled
    -Dlibav=disabled
    -Dlibnice=disabled
    -Dbase=enabled
    -Dgood=enabled
    -Dugly=disabled
    -Dbad=disabled
    -Ddevtools=disabled
    -Dges=disabled
    -Drtsp_server=disabled
    -Dvaapi=disabled
    -Dsharp=disabled
    -Drs=disabled
    -Dgst-examples=disabled
    -Dtls=disabled
    -Dqt5=disabled
    -Dtools=disabled
    )
  else( WIN32 )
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
    -Dgst-plugins-good:v4l2=enabled
    -Dgst-plugins-good:videofilter=enabled
    -Dgst-plugins-good:y4m=enabled
    )
  endif( WIN32 )

  # Resolve dependencies (glib, pango, cairo, harfbuzz, ...) against vcpkg's
  # prebuilt MSVC-ABI libraries instead of MSYS2's mismatched-ABI pkg-config,
  # or Meson's own wrap/source-download fallback. See external/vcpkg.json.
  # Also put vcpkg's glib host tools (glib-mkenums, glib-genmarshal, ...) and
  # its runtime DLL dir on PATH: without this, find_program('glib-mkenums')
  # fails and Meson falls back to building glib as an internal subproject
  # just to get that tool -- which then collides with the glib-2.0 dependency
  # already resolved via pkg-config above ("Tried to override dependency
  # 'glib-2.0' which has already been resolved").
  # ExternalProject_Add re-splits COMMAND arguments on ";" when it expands
  # ${GSTREAMER_ENV} below, so every real ";" already inside $ENV{PATH} has
  # to become the generator-expression placeholder too -- otherwise only
  # the two separators we add ourselves survive and PATH gets shredded into
  # dozens of bogus, space-joined argv entries.
  if( WIN32 )
    # The MSVC-ABI dependencies (glib, pkgconf, ...) are provided by vcpkg-host.
    string(REPLACE ";" "$<SEMICOLON>" GSTREAMER_HOST_PATH "$ENV{PATH}")

    set(GSTREAMER_ENV
      ${CMAKE_COMMAND} -E env
      "PATH=${VCPKG_INSTALLED_DIR}/tools/glib$<SEMICOLON>${VCPKG_INSTALLED_DIR}/bin$<SEMICOLON>${GSTREAMER_HOST_PATH}"
      "PKG_CONFIG=${VCPKG_PKGCONF_EXECUTABLE}"
      "PKG_CONFIG_PATH=${VCPKG_PKGCONFIG_DIR}"
      --
    )
    set(GSTREAMER_DEPENDS gstreamer-fetch vcpkg-host)
    set(GSTREAMER_INSTALL_ARGS --destdir ${EXTERNAL_INSTALL_PREFIX}/${proj})
  else( WIN32 )
    # Dependencies come from the system (pkg-config); install directly into the
    # prefix with a plain lib/ directory, so that lib/pkgconfig is found by OpenCV.
    set(GSTREAMER_ENV "")
    set(GSTREAMER_DEPENDS gstreamer-fetch)
    list(APPEND GSTREAMER_ARGS
      --prefix=${EXTERNAL_INSTALL_PREFIX}/${proj}
      --libdir=lib)
    set(GSTREAMER_INSTALL_ARGS "")
  endif( WIN32 )

  ExternalProject_Add(
    ${proj}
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
      ${GSTREAMER_ENV} ${Meson_EXECUTABLE} install -C ${EXTERNAL_BUILD_PREFIX}/${proj} ${GSTREAMER_INSTALL_ARGS}
    )

  if(NOT WIN32)
    add_to_env(${proj}/lib)
  endif()

endmacro()

# ${GSTREAMER_ARGS} --prefix=${EXTERNAL_INSTALL_PREFIX}/${proj} ${EXTERNAL_BUILD_PREFIX}/${proj} ${EXTERNAL_SOURCE_PREFIX}/gstreamer
#env CC=@CMAKE_C_COMPILER@ ${Meson_EXECUTABLE} ${dpdk_args} --prefix=${EXTERNAL_INSTALL_PREFIX}/${proj} ${EXTERNAL_BUILD_PREFIX}/${proj}  ${EXTERNAL_SOURCE_PREFIX}/gstreamer
#    BUILD_COMMAND
#      ${Ninja_EXECUTABLE} -C ${EXTERNAL_BUILD_PREFIX}/${proj}
#    INSTALL_COMMAND
#      ${Ninja_EXECUTABLE} -C ${EXTERNAL_BUILD_PREFIX}/${proj} install)