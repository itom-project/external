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
# along with multipoint. If not, see <http://www.gnu.org/licenses/>.


#
# Qt fetch
#
macro(fetch_qt)
  # The Qt modules are submodules of qt5.git. They are not cloned by ExternalProject
  # (GIT_SUBMODULES "", CMP0097) but in the patch step with --depth 1 (--recursive:
  # some modules have nested submodules, e.g. qttools/src/assistant/qlitehtml):
  #  - GIT_SHALLOW only applies to the main repository, the submodules would be cloned
  #    with their complete history;
  #  - the submodule list is part of ExternalProject's git info: changing
  #    EXTERNAL_QT_MODULES would delete and clone the whole Qt source directory again
  #    (and rebuild all of Qt). Now only the patch step runs again and adds the
  #    new modules.
  find_package(Git REQUIRED)
  ExternalProject_Add(
    qt-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qt
    GIT_REPOSITORY ${EXTERNAL_REPO_QT}
    GIT_TAG v${EXTERNAL_VERSION_QT}
    GIT_SUBMODULES ""
    GIT_SHALLOW TRUE
    GIT_PROGRESS TRUE
    PATCH_COMMAND ${GIT_EXECUTABLE} -C ${EXTERNAL_SOURCE_PREFIX}/qt
      submodule update --init --recursive --depth 1 --progress ${EXTERNAL_QT_MODULES}
    USES_TERMINAL_PATCH 1
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()


#
# Qt compile
#
macro(compile_qt)
  set(proj qt-host)

  # EXTERNAL_PARALLEL_JOBS: see external_setup.cmake.
  # QtWebEngine builds Chromium with its own, internal ninja call. Its job limit is
  # taken from the environment variable NINJAFLAGS *at configure time* (Qt 6:
  # cmake/Functions.cmake, add_ninja_command); without it, Chromium is built with
  # as many jobs as cores, regardless of EXTERNAL_PARALLEL_JOBS (about 1 GB RAM per
  # job). NINJAJOBS was only used by the qmake based Qt 5 build.
  set(QT_WEBENGINE_JOBS_ENV ${CMAKE_COMMAND} -E env NINJAFLAGS=-j${EXTERNAL_PARALLEL_JOBS})
  if(EXTERNAL_QT_SEPARATE_WEBENGINE)
    # QtWebEngine is not part of this build (built as qtwebengine-host below)
    set(QT_CONFIGURE_JOBS_ENV "")
  else()
    set(QT_CONFIGURE_JOBS_ENV ${QT_WEBENGINE_JOBS_ENV})
  endif()
  # Qt6 configure expects a comma separated list without blanks
  list(JOIN EXTERNAL_QT_MODULES "," EXTERNAL_QT_MODULES_JOINED)
  ExternalProject_Add(
    ${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qt
    DOWNLOAD_COMMAND ""
    DEPENDS qt-fetch
    CONFIGURE_COMMAND ${QT_CONFIGURE_JOBS_ENV} ${EXTERNAL_SOURCE_PREFIX}/qt/configure
      #-xcb 
      #-xcb-xlib
      #-bundled-xcb-input
      -submodules ${EXTERNAL_QT_MODULES_JOINED}
      -prefix ${EXTERNAL_INSTALL_PREFIX}/qt-host
      -release
      -shared
    BUILD_COMMAND ${CMAKE_COMMAND} -E env NINJAJOBS=-j${EXTERNAL_PARALLEL_JOBS}
      ${CMAKE_COMMAND} --build ${EXTERNAL_BUILD_PREFIX}/qt-host --parallel ${EXTERNAL_PARALLEL_JOBS}
    INSTALL_COMMAND ${CMAKE_COMMAND} --install ${EXTERNAL_BUILD_PREFIX}/qt-host
  )

  add_to_env(${proj}/lib)

  # Target that marks "Qt is completely built and installed" (including
  # QtWebEngine). Other externals may depend on it, see external_setup.cmake.
  if(EXTERNAL_QT_SEPARATE_WEBENGINE)
    set(EXTERNAL_QT_DONE_TARGET qtwebengine-host)
  else()
    set(EXTERNAL_QT_DONE_TARGET ${proj})
  endif()

  # Since Qt 6.12, QtWebEngine is released separately: build it as additional
  # Qt module against the Qt installed by qt-host (qt-configure-module) and
  # install it into the same prefix.
  if(EXTERNAL_QT_SEPARATE_WEBENGINE)
    # The Chromium sources are the submodule src/3rdparty. GIT_SHALLOW only applies
    # to the main repository, the submodule would be cloned with its complete history
    # (many GB). Therefore no submodules are cloned by ExternalProject (CMP0097) and
    # the submodule is fetched with --depth 1 in the patch step instead.
    find_package(Git REQUIRED)
    ExternalProject_Add(
      qtwebengine-fetch
      SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
      GIT_REPOSITORY ${EXTERNAL_REPO_QTWEBENGINE}
      GIT_TAG v${EXTERNAL_VERSION_QTWEBENGINE}
      GIT_SUBMODULES ""
      GIT_SHALLOW TRUE
      GIT_PROGRESS TRUE
      PATCH_COMMAND ${GIT_EXECUTABLE} -C ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
        submodule update --init --recursive --depth 1 --progress src/3rdparty
      USES_TERMINAL_PATCH 1
      CONFIGURE_COMMAND ""
      BUILD_COMMAND ""
      INSTALL_COMMAND ""
    )
    if(WIN32)
      set(QT_CONFIGURE_MODULE ${EXTERNAL_INSTALL_PREFIX}/qt-host/bin/qt-configure-module.bat)
    else()
      set(QT_CONFIGURE_MODULE ${EXTERNAL_INSTALL_PREFIX}/qt-host/bin/qt-configure-module)
    endif()
    ExternalProject_Add(
      qtwebengine-host
      # Ninja: run the steps in the console pool, i.e. one external project at a
      # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
      USES_TERMINAL_CONFIGURE 1
      USES_TERMINAL_BUILD 1
      USES_TERMINAL_INSTALL 1
      SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
      BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/qtwebengine-host
      DOWNLOAD_COMMAND ""
      DEPENDS qtwebengine-fetch ${proj}
      # QT_GENERATE_SBOM=OFF: no SBOM (software bill of materials) files; they are not
      # needed and would require the Python package spdx-tools (warning otherwise).
      CONFIGURE_COMMAND ${QT_WEBENGINE_JOBS_ENV}
        ${QT_CONFIGURE_MODULE} ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
        -- -DQT_GENERATE_SBOM=OFF
      BUILD_COMMAND ${QT_WEBENGINE_JOBS_ENV}
        ${CMAKE_COMMAND} --build ${EXTERNAL_BUILD_PREFIX}/qtwebengine-host
        --parallel ${EXTERNAL_PARALLEL_JOBS}
      INSTALL_COMMAND ${CMAKE_COMMAND} --install ${EXTERNAL_BUILD_PREFIX}/qtwebengine-host
    )
  endif()

endmacro()