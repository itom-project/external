# - itom software -
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2026, Institut fuer Technische Optik (ITO),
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

# GLib (glib-2.0, gobject-2.0, gio-2.0, gmodule-2.0) is built from source with
# Meson. It is only needed by GStreamer (and, through GStreamer, OpenCV) on
# Linux/macOS, and only built if the system has no GLib. Not used on Windows.
# Requires meson and ninja (e.g. "sudo apt install meson ninja-build").

#
# GLib fetch
#
macro(fetch_glib)
  ExternalProject_Add(
    glib-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/glib
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/glib
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/glib
    GIT_REPOSITORY ${EXTERNAL_REPO_GLIB}
    GIT_TAG ${EXTERNAL_VERSION_GLIB}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()

#
# GLib compile
#
macro(compile_glib)
  set(proj glib-host)

  if(WIN32)
    message(FATAL_ERROR "GLib is not built on Windows (only needed by GStreamer, which is not used there).")
  endif()

  find_program(Meson_EXECUTABLE meson)
  if(NOT Meson_EXECUTABLE)
    message(FATAL_ERROR "GLib: 'meson' is required to build GLib (e.g. 'pip install meson'). "
      "Install it, install the system GLib (e.g. libglib2.0-dev) or disable GStreamer (-DEXTERNAL_WITH_GSTREAMER=OFF).")
  endif()

  set(GLIB_ARGS
    --buildtype=release
    --prefix=${EXTERNAL_INSTALL_DIR_GLIB}
    --libdir=lib
    -Dtests=false
    -Dintrospection=disabled
    -Ddocumentation=false
    -Dman-pages=disabled
    -Dnls=disabled
    -Dsysprof=disabled
  )

  set(GLIB_ENV "")
  set(GLIB_DEPENDS glib-fetch)
  # macOS: universal in one build, no libraries of Homebrew (pkg-config); PCRE2 is built
  # from GLib's subproject (linked statically), libffi and libiconv come from macOS.
  if(APPLE)
    set(GLIB_ENV ${EXTERNAL_MACOS_UNIVERSAL_FLAGS_ENV})
    list(APPEND GLIB_ARGS --force-fallback-for=pcre2)
  endif()

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_GLIB}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/glib
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    DOWNLOAD_COMMAND ""
    DEPENDS ${GLIB_DEPENDS}
    CONFIGURE_COMMAND
      ${GLIB_ENV} ${Meson_EXECUTABLE} setup ${EXTERNAL_BUILD_PREFIX}/${proj} ${EXTERNAL_SOURCE_PREFIX}/glib ${GLIB_ARGS}
    BUILD_COMMAND
      ${GLIB_ENV} ${Meson_EXECUTABLE} compile -C ${EXTERNAL_BUILD_PREFIX}/${proj} -j ${EXTERNAL_PARALLEL_JOBS}
    INSTALL_COMMAND
      ${GLIB_ENV} ${Meson_EXECUTABLE} install -C ${EXTERNAL_BUILD_PREFIX}/${proj}
  )

  external_add_cleanup_step(${proj})
  add_to_env(${EXTERNAL_INSTALL_NAME_GLIB}/lib)
  force_build(${proj})
endmacro()
