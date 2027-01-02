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
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/qt
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/qt
    GIT_REPOSITORY ${EXTERNAL_REPO_QT}
    GIT_TAG v${EXTERNAL_VERSION_QT}
    GIT_SUBMODULES ""
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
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
  #
  # Windows: as described in Qt's build documentation, all Qt steps (configure,
  # build, install) run inside the Visual Studio x64 developer environment
  # (vcvars64.bat), see external_vsdevenv_wrapper() in external_macros.cmake.
  # Additionally, CMake would find MinGW libraries (zlib, OpenSSL, PCRE2, ...)
  # via the PATH-derived prefixes - unusable with MSVC - so all MSYS2 prefixes
  # on PATH are ignored.
  set(QT_CMAKE ${CMAKE_COMMAND})
  set(QT_EXTRA_CMAKE_ARGS "")
  external_vsdevenv_wrapper(QT_RUN)
  if(WIN32)
    set(QT_CMAKE cmake)
    set(_qt_ignore_prefixes "")
    set(_qt_env_path "$ENV{PATH}")
    foreach(_qt_p IN LISTS _qt_env_path)
      file(TO_CMAKE_PATH "${_qt_p}" _qt_p)
      string(TOLOWER "${_qt_p}" _qt_p_lower)
      if(_qt_p_lower MATCHES "/msys[0-9]*/(mingw32|mingw64|ucrt64|clang64|clangarm64|usr)/bin/?$")
        get_filename_component(_qt_prefix "${_qt_p}" DIRECTORY)
        list(APPEND _qt_ignore_prefixes "${_qt_prefix}")
      endif()
    endforeach()
    list(REMOVE_DUPLICATES _qt_ignore_prefixes)
    if(_qt_ignore_prefixes)
      # "|" is turned back into ";" by LIST_SEPARATOR below
      list(JOIN _qt_ignore_prefixes "|" _qt_ignore_prefixes)
      set(QT_EXTRA_CMAKE_ARGS "-DCMAKE_IGNORE_PREFIX_PATH=${_qt_ignore_prefixes}")
      message(STATUS "Qt: ignoring MSYS2 prefixes ${_qt_ignore_prefixes}")
    endif()
  endif()
  # macOS with the Command Line Tools only (no Xcode): Qt stops with "Can't determine
  # Xcode version", although qtbase and the other modules build with the Command Line
  # Tools. Skip this check then. QtWebEngine still requires Xcode (Metal Toolchain).
  if(APPLE)
    execute_process(COMMAND xcodebuild -version
      RESULT_VARIABLE _qt_xcodebuild_result OUTPUT_QUIET ERROR_QUIET)
    if(NOT _qt_xcodebuild_result EQUAL 0)
      message(STATUS "Qt: Xcode not found (Command Line Tools only), "
        "QT_NO_XCODE_MIN_VERSION_CHECK=ON. QtWebEngine requires Xcode with the Metal Toolchain.")
      list(APPEND QT_EXTRA_CMAKE_ARGS "-DQT_NO_XCODE_MIN_VERSION_CHECK=ON")
    endif()
    unset(_qt_xcodebuild_result)
    # Universal build (arm64 and x86_64, QtWebEngine builds Chromium per architecture and
    # merges it with lipo) for EXTERNAL_OSX_DEPLOYMENT_TARGET. Libraries of Homebrew or
    # MacPorts (libpng, libjpeg, freetype, harfbuzz, pcre2, zstd, ...) must not be used:
    # they are single architecture and missing on the computers that download the
    # externals. Qt uses its bundled copies instead.
    # "|" is turned back into ";" by LIST_SEPARATOR below
    list(JOIN EXTERNAL_OSX_ARCHITECTURES "|" _qt_archs)
    list(JOIN EXTERNAL_MACOS_IGNORE_PREFIXES "|" _qt_ignore_prefixes)
    list(APPEND QT_EXTRA_CMAKE_ARGS
      "-DCMAKE_OSX_ARCHITECTURES=${_qt_archs}"
      "-DCMAKE_OSX_DEPLOYMENT_TARGET=${EXTERNAL_OSX_DEPLOYMENT_TARGET}"
      "-DCMAKE_IGNORE_PREFIX_PATH=${_qt_ignore_prefixes}"
      "-DFEATURE_pkg_config=OFF")
    unset(_qt_archs)
    unset(_qt_ignore_prefixes)
  endif()
  # Use the Python built by python-host (compile_python(), built before Qt): it has
  # the packages required by QtWebEngine (e.g. html5lib), and Chromium's build is
  # run with it as well.
  set(QT_DEPENDS qt-fetch)
  if(EXTERNAL_PYTHON_EXECUTABLE)
    list(APPEND QT_EXTRA_CMAKE_ARGS "-DPython3_EXECUTABLE=${EXTERNAL_PYTHON_EXECUTABLE}")
    if(TARGET python-host)
      list(APPEND QT_DEPENDS python-host)
    endif()
  endif()
  # Parallel jobs depending on the RAM: the configure and build steps of Qt and
  # QtWebEngine are run by script/external_qt_jobs.cmake, which determines the number
  # of jobs from the RAM that is available when the step starts:
  # (available RAM - 1 GB) / RAM per job, at least 1, at most EXTERNAL_PARALLEL_JOBS.
  # Qt needs about 2.5 GB per job (MSVC with precompiled headers: 12 jobs work with
  # 32 GB, 24 jobs do not), QtWebEngine (Chromium) about 3 GB per job.
  # EXTERNAL_QT_PARALLEL_JOBS and EXTERNAL_QTWEBENGINE_PARALLEL_JOBS set them explicitly.
  set(EXTERNAL_QT_PARALLEL_JOBS "" CACHE STRING
    "Parallel jobs of the Qt build (empty: depending on the available RAM, at most EXTERNAL_PARALLEL_JOBS)")
  set(EXTERNAL_QTWEBENGINE_PARALLEL_JOBS "" CACHE STRING
    "Parallel jobs of the QtWebEngine build (empty: depending on the available RAM, at most EXTERNAL_PARALLEL_JOBS)")
  foreach(_qt_jobs_var EXTERNAL_QT_PARALLEL_JOBS EXTERNAL_QTWEBENGINE_PARALLEL_JOBS)
    if(${_qt_jobs_var} AND NOT ${_qt_jobs_var} MATCHES "^[1-9][0-9]*$")
      message(FATAL_ERROR "${_qt_jobs_var} must be empty or a positive integer, got '${${_qt_jobs_var}}'.")
    endif()
  endforeach()
  set(QT_JOBS_RUN ${CMAKE_COMMAND} -DMB_PER_JOB=2560 -DMAX_JOBS=${EXTERNAL_PARALLEL_JOBS}
    -DJOBS=${EXTERNAL_QT_PARALLEL_JOBS} -P ${EXTERNAL_ROOT_DIR}/script/external_qt_jobs.cmake --)
  set(QT_WEBENGINE_JOBS_RUN ${CMAKE_COMMAND} -DMB_PER_JOB=3072 -DMAX_JOBS=${EXTERNAL_PARALLEL_JOBS}
    -DJOBS=${EXTERNAL_QTWEBENGINE_PARALLEL_JOBS} -P ${EXTERNAL_ROOT_DIR}/script/external_qt_jobs.cmake --)
  message(STATUS "Qt / QtWebEngine: parallel jobs depending on the available RAM at build time "
    "(2.5 / 3 GB per job, at most ${EXTERNAL_PARALLEL_JOBS})")
  set(QT_WEBENGINE_JOBS_ENV ${CMAKE_COMMAND} -E env)
  # Some of Chromium's build tools do not use Python3_EXECUTABLE, but call "python"
  # from PATH (e.g. tools/protoc_wrapper/protoc-gen-ts_proto.bat). On Windows, this
  # may otherwise be the Microsoft Store placeholder ("Python was not found"). Put
  # the directory of the python-host interpreter first on PATH.
  if(EXTERNAL_PYTHON_EXECUTABLE)
    get_filename_component(_qt_python_dir "${EXTERNAL_PYTHON_EXECUTABLE}" DIRECTORY)
    list(APPEND QT_WEBENGINE_JOBS_ENV --modify "PATH=path_list_prepend:${_qt_python_dir}")
  endif()
  # macOS: bison and flex of the system are too old for Chromium (bison 2.3). Homebrew's
  # bison and flex are keg-only (not on PATH), so put their bin directories first.
  if(APPLE)
    foreach(_qt_keg IN ITEMS bison flex)
      foreach(_qt_brew_prefix IN ITEMS /opt/homebrew /usr/local)
        if(IS_DIRECTORY "${_qt_brew_prefix}/opt/${_qt_keg}/bin")
          list(APPEND QT_WEBENGINE_JOBS_ENV
            --modify "PATH=path_list_prepend:${_qt_brew_prefix}/opt/${_qt_keg}/bin")
          break()
        endif()
      endforeach()
    endforeach()
  endif()
  if(EXTERNAL_QT_SEPARATE_WEBENGINE)
    # QtWebEngine is not part of this build (built as qtwebengine-host below)
    set(QT_CONFIGURE_JOBS_ENV ${QT_JOBS_RUN})
    set(QT_BUILD_JOBS_RUN ${QT_JOBS_RUN})
  else()
    set(QT_CONFIGURE_JOBS_ENV ${QT_WEBENGINE_JOBS_RUN} ${QT_WEBENGINE_JOBS_ENV})
    set(QT_BUILD_JOBS_RUN ${QT_WEBENGINE_JOBS_RUN})
  endif()
  if(WIN32)
    set(QT_CONFIGURE_SCRIPT ${EXTERNAL_SOURCE_PREFIX}/qt/configure.bat)
  else()
    set(QT_CONFIGURE_SCRIPT ${EXTERNAL_SOURCE_PREFIX}/qt/configure)
  endif()
  # Arguments after "--" are passed by configure directly to CMake
  if(QT_EXTRA_CMAKE_ARGS)
    set(QT_CONFIGURE_CMAKE_ARGS -- ${QT_EXTRA_CMAKE_ARGS})
  else()
    set(QT_CONFIGURE_CMAKE_ARGS "")
  endif()
  # Qt6 configure expects a comma separated list without blanks
  list(JOIN EXTERNAL_QT_MODULES "," EXTERNAL_QT_MODULES_JOINED)
  # EXTERNAL_QT_WEBENGINE_ONLY (see external_setup.cmake): Qt is already installed,
  # only QtWebEngine is built
  if(NOT EXTERNAL_QT_WEBENGINE_ONLY)
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_QT}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qt
    DOWNLOAD_COMMAND ""
    DEPENDS ${QT_DEPENDS}
    LIST_SEPARATOR |
    CONFIGURE_COMMAND ${QT_CONFIGURE_JOBS_ENV} ${QT_RUN} ${QT_CONFIGURE_SCRIPT}
      #-xcb
      #-xcb-xlib
      #-bundled-xcb-input
      -submodules ${EXTERNAL_QT_MODULES_JOINED}
      -prefix ${EXTERNAL_INSTALL_DIR_QT}
      -release
      -shared
      ${QT_CONFIGURE_CMAKE_ARGS}
    BUILD_COMMAND ${QT_BUILD_JOBS_RUN}
      ${QT_RUN} ${QT_CMAKE} --build ${EXTERNAL_BUILD_PREFIX}/qt-host --parallel @JOBS@
    INSTALL_COMMAND ${QT_RUN} ${QT_CMAKE} --install ${EXTERNAL_BUILD_PREFIX}/qt-host
  )

  external_add_cleanup_step(${proj})
  endif()
  add_to_env(${EXTERNAL_INSTALL_NAME_QT}/lib)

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
    # Linux arm64: SME2 is turned off in Chromium's ffmpeg if the assembler does not
    # know it (e.g. Ubuntu 22.04 / JetPack 6), see the script
    set(_qtwe_sme2_patch "")
    if(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
      set(_qtwe_sme2_patch
        COMMAND ${CMAKE_COMMAND} -DQTWEBENGINE_SOURCE_DIR=${EXTERNAL_SOURCE_PREFIX}/qtwebengine
          -DC_COMPILER=${CMAKE_C_COMPILER} -DWORK_DIR=${EXTERNAL_TMP_PREFIX}/qtwebengine-fetch
          -P ${EXTERNAL_ROOT_DIR}/cmake/patches/qtwebengine-arm64-sme2.cmake)
    endif()
    # Reminder: the SME2 fix was checked with these versions. After an update of Qt or
    # QtWebEngine, check cmake/patches/qtwebengine-arm64-sme2.cmake (still needed? do
    # the replaced lines still exist?) and update the versions here.
    set(_qtwe_sme2_checked_qt 6.12.0)
    set(_qtwe_sme2_checked_qtwebengine 6.140.0)
    if(NOT EXTERNAL_VERSION_QT VERSION_EQUAL _qtwe_sme2_checked_qt OR
       NOT EXTERNAL_VERSION_QTWEBENGINE VERSION_EQUAL _qtwe_sme2_checked_qtwebengine)
      message(WARNING "Qt ${EXTERNAL_VERSION_QT} / QtWebEngine ${EXTERNAL_VERSION_QTWEBENGINE}: "
        "the SME2 fix for Linux arm64 (cmake/patches/qtwebengine-arm64-sme2.cmake) was checked "
        "with Qt ${_qtwe_sme2_checked_qt} / QtWebEngine ${_qtwe_sme2_checked_qtwebengine}. "
        "Check if it is still needed and update the versions in cmake/macros/external-macro-qt.cmake.")
    endif()
    ExternalProject_Add(
      qtwebengine-fetch
      SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
      BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
      INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
      GIT_REPOSITORY ${EXTERNAL_REPO_QTWEBENGINE}
      GIT_TAG v${EXTERNAL_VERSION_QTWEBENGINE}
      GIT_SUBMODULES ""
      GIT_SHALLOW TRUE
      GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
      GIT_PROGRESS TRUE
      PATCH_COMMAND ${GIT_EXECUTABLE} -C ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
        submodule update --init --recursive --depth 1 --progress src/3rdparty
      # source fixes for MSVC >= 19.5x (VS 2026), see the script
      COMMAND ${CMAKE_COMMAND} -DQTWEBENGINE_SOURCE_DIR=${EXTERNAL_SOURCE_PREFIX}/qtwebengine
        -P ${EXTERNAL_ROOT_DIR}/cmake/patches/qtwebengine-msvc-fixes.cmake
      ${_qtwe_sme2_patch}
      USES_TERMINAL_PATCH 1
      CONFIGURE_COMMAND ""
      BUILD_COMMAND ""
      INSTALL_COMMAND ""
    )
    if(WIN32)
      set(QT_CONFIGURE_MODULE ${EXTERNAL_INSTALL_DIR_QT}/bin/qt-configure-module.bat)
    else()
      set(QT_CONFIGURE_MODULE ${EXTERNAL_INSTALL_DIR_QT}/bin/qt-configure-module)
    endif()
    set(QT_WEBENGINE_DEPENDS qtwebengine-fetch)
    if(TARGET ${proj})
      list(APPEND QT_WEBENGINE_DEPENDS ${proj})
    elseif(TARGET python-host)
      list(APPEND QT_WEBENGINE_DEPENDS python-host)
    endif()
    ExternalProject_Add(
      qtwebengine-host
      INSTALL_DIR ${EXTERNAL_INSTALL_DIR_QT}
      STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/qtwebengine-host
      TMP_DIR ${EXTERNAL_TMP_PREFIX}/qtwebengine-host
      # Ninja: run the steps in the console pool, i.e. one external project at a
      # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
      USES_TERMINAL_CONFIGURE 1
      USES_TERMINAL_BUILD 1
      USES_TERMINAL_INSTALL 1
      SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
      BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/qtwebengine-host
      DOWNLOAD_COMMAND ""
      DEPENDS ${QT_WEBENGINE_DEPENDS}
      LIST_SEPARATOR |
      # QT_GENERATE_SBOM=OFF: no SBOM (software bill of materials) files; they are not
      # needed and would require the Python package spdx-tools (warning otherwise).
      CONFIGURE_COMMAND ${QT_WEBENGINE_JOBS_RUN} ${QT_WEBENGINE_JOBS_ENV}
        ${QT_RUN} ${QT_CONFIGURE_MODULE} ${EXTERNAL_SOURCE_PREFIX}/qtwebengine
        -- -DQT_GENERATE_SBOM=OFF ${QT_EXTRA_CMAKE_ARGS}
      BUILD_COMMAND ${QT_WEBENGINE_JOBS_RUN} ${QT_WEBENGINE_JOBS_ENV}
        ${QT_RUN} ${QT_CMAKE} --build ${EXTERNAL_BUILD_PREFIX}/qtwebengine-host
        --parallel @JOBS@
      INSTALL_COMMAND ${QT_RUN} ${QT_CMAKE} --install ${EXTERNAL_BUILD_PREFIX}/qtwebengine-host
    )
    external_add_cleanup_step(qtwebengine-host)
  endif()

endmacro()
