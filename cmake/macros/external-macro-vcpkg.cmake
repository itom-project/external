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
# vcpkg fetch
#
# Provides prebuilt, MSVC-ABI libraries for dependencies that GStreamer's Meson
# build would otherwise download and compile from source (see fetch_gstreamer/
# compile_gstreamer in external-macro-gstreamer.cmake). See external/vcpkg.json
# for the exact port list and why a few dependencies (libsoup, lame, dv) are
# deliberately left out of it.
#
macro(fetch_vcpkg)
  ExternalProject_Add(
    vcpkg-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/vcpkg
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/vcpkg
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/vcpkg
    GIT_REPOSITORY ${EXTERNAL_REPO_VCPKG}
    GIT_TAG ${EXTERNAL_VERSION_VCPKG}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()

#
# vcpkg compile (bootstrap + manifest install)
#
macro(compile_vcpkg)
  set(proj vcpkg-host)

  set(VCPKG_TRIPLET x64-windows)
  set(VCPKG_INSTALLED_DIR ${EXTERNAL_INSTALL_DIR_VCPKG}/vcpkg_installed/${VCPKG_TRIPLET} CACHE PATH "vcpkg manifest install output" FORCE)
  set(VCPKG_PKGCONFIG_DIR ${VCPKG_INSTALLED_DIR}/lib/pkgconfig CACHE PATH "vcpkg pkgconfig directory" FORCE)
  set(VCPKG_PKGCONF_EXECUTABLE ${VCPKG_INSTALLED_DIR}/tools/pkgconf/pkgconf.exe CACHE FILEPATH "vcpkg-provided pkgconf executable" FORCE)

  # vcpkg builds its ports with the cmake / ninja found on PATH: run it inside
  # the Visual Studio developer environment (see external_vsdevenv_wrapper()).
  external_vsdevenv_wrapper(VCPKG_RUN)

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_VCPKG}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/vcpkg
    DOWNLOAD_COMMAND ""
    DEPENDS vcpkg-fetch
    CONFIGURE_COMMAND
      ${VCPKG_RUN} ${EXTERNAL_SOURCE_PREFIX}/vcpkg/bootstrap-vcpkg.bat -disableMetrics
    # VCPKG_MAX_CONCURRENCY: number of parallel jobs of the port builds
    BUILD_COMMAND
      ${CMAKE_COMMAND} -E env VCPKG_MAX_CONCURRENCY=${EXTERNAL_PARALLEL_JOBS}
      ${VCPKG_RUN} ${EXTERNAL_SOURCE_PREFIX}/vcpkg/vcpkg.exe install
        --triplet ${VCPKG_TRIPLET}
        --x-manifest-root=${EXTERNAL_ROOT_DIR}
        --x-install-root=${EXTERNAL_INSTALL_DIR_VCPKG}/vcpkg_installed
        --x-buildtrees-root=${EXTERNAL_BUILD_PREFIX}/${proj}/buildtrees
        --downloads-root=${EXTERNAL_BUILD_PREFIX}/${proj}/downloads
    INSTALL_COMMAND ""
  )
  external_add_cleanup_step(${proj})
endmacro()
