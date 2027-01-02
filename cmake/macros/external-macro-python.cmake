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

# Resources and Instructions: https://www.tcpdump.org/

#
# python fetch
#
macro(fetch_python)
  ExternalProject_Add(
    python-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/python
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/python
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/python
    GIT_REPOSITORY ${EXTERNAL_REPO_PYTHON}
    GIT_TAG v${EXTERNAL_VERSION_PYTHON}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()


#
# python compile
#
# Python is built first (before Qt), since its python executable is also used to
# build other externals (QtWebEngine). After the build, the packages listed in
# EXTERNAL_PYTHON_PIP_PACKAGES (external_components.cmake) are installed with pip.
#
# Sets EXTERNAL_PYTHON_EXECUTABLE to the python executable of python-host.
#
macro(compile_python)
  set(proj python-host)
  set(PYTHON_INSTALL_DIR ${EXTERNAL_INSTALL_DIR_PYTHON})

  if( WIN32 )
    # Run build.bat inside the Visual Studio developer environment (see
    # external_vsdevenv_wrapper()). CPython's PCbuild/python.props only maps
    # Visual Studio versions it knows to a platform toolset and otherwise
    # falls back to v140 (VS 2015) - e.g. CPython 3.13 with VS 2026. Therefore
    # pass the toolset of the compiler used for this build explicitly, as
    # environment variable (MSBuild reads environment variables as properties;
    # "/p:PlatformToolset=..." would be split at "=" by the batch files).
    # build.bat builds into PCbuild/amd64 of the source tree (and fetches the
    # external libraries of CPython, e.g. OpenSSL, zlib, libffi, sqlite).
    external_vsdevenv_wrapper(PYTHON_RUN)
    set(Python_Configure_Command ${CMAKE_COMMAND} -E echo "Skipping configure step.")
    set(Python_Build_Command ${CMAKE_COMMAND} -E env)
    if( MSVC_TOOLSET_VERSION )
      list(APPEND Python_Build_Command PlatformToolset=v${MSVC_TOOLSET_VERSION})
    endif()
    list(APPEND Python_Build_Command
      ${PYTHON_RUN} ${EXTERNAL_SOURCE_PREFIX}/python/PCbuild/build.bat -p x64 -c Release)
    # Install with CPython's own layout tool (PC/layout): python.exe, Lib, DLLs,
    # include and libs (dev files for embedding Python into itom), pip and venv.
    set(PYTHON_BUILD_DIR ${EXTERNAL_SOURCE_PREFIX}/python/PCbuild/amd64)
    set(Python_Install_Command
      ${PYTHON_BUILD_DIR}/python.exe ${EXTERNAL_SOURCE_PREFIX}/python/PC/layout
        --source ${EXTERNAL_SOURCE_PREFIX}/python
        --build ${PYTHON_BUILD_DIR}
        --copy ${PYTHON_INSTALL_DIR}
        --preset-default
        --include-dev
        --include-pip
        --include-venv)
    set(EXTERNAL_PYTHON_EXECUTABLE ${PYTHON_INSTALL_DIR}/python.exe)
  else()
    # CPython is an autotools project: configure + make (out-of-tree in BINARY_DIR)
    # --enable-shared: itom embeds Python. With the static libpython3.x.a, the Python
    # symbols are not exported by qitom, so extension modules (lib-dynload/_datetime,
    # numpy, ...) cannot be loaded ("failed to import the Python datetime C-API").
    # The rpath lets python3 find libpython3.x.so; the relocate step makes it
    # relative ($ORIGIN/../lib). LDFLAGS_NODIST (instead of LDFLAGS) is only used to
    # build Python itself and is not stored in sysconfig, so extension modules built
    # later (e.g. by pip) do not get the absolute rpath.
    set(Python_Configure_Command ${EXTERNAL_SOURCE_PREFIX}/python/configure
      --prefix=${PYTHON_INSTALL_DIR} --enable-optimizations --enable-shared
      LDFLAGS_NODIST=-Wl,-rpath,${PYTHON_INSTALL_DIR}/lib)
    # macOS: OpenSSL (ssl, hashlib) and xz (lzma) are externals (openssl-host, xz-host), not
    # the libraries of Homebrew. pkg-config only finds these two (no other Homebrew library
    # is linked), the bundled libmpdec is used (_decimal). With EXTERNAL_MACOS_UNIVERSAL,
    # Python is built for arm64 and x86_64 (universal2); the pip packages are made universal
    # by the steps universal-wheels-<arch> below.
    set(_python_env "")
    if(APPLE)
      list(APPEND Python_Configure_Command
        --with-openssl=${EXTERNAL_INSTALL_DIR_OPENSSL}
        --without-system-libmpdec)
      if(EXTERNAL_MACOS_UNIVERSAL)
        list(APPEND Python_Configure_Command
          --enable-universalsdk --with-universal-archs=universal2)
      endif()
      set(_python_env ${CMAKE_COMMAND} -E env
        MACOSX_DEPLOYMENT_TARGET=${EXTERNAL_OSX_DEPLOYMENT_TARGET}
        "PKG_CONFIG_LIBDIR=${EXTERNAL_INSTALL_DIR_XZ}/lib/pkgconfig:${EXTERNAL_INSTALL_DIR_OPENSSL}/lib/pkgconfig")
      set(Python_Configure_Command ${_python_env} ${Python_Configure_Command})
    endif()
    set(Python_Build_Command ${_python_env} ${EXTERNAL_MAKE_EXECUTABLE} -j${EXTERNAL_PARALLEL_JOBS})
    set(Python_Install_Command ${EXTERNAL_MAKE_EXECUTABLE} install)
    set(EXTERNAL_PYTHON_EXECUTABLE ${PYTHON_INSTALL_DIR}/bin/python3)
  endif()

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_PYTHON}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/python
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    DOWNLOAD_COMMAND ""
    DEPENDS python-fetch
    CONFIGURE_COMMAND ${Python_Configure_Command}
    BUILD_COMMAND ${Python_Build_Command}
    INSTALL_COMMAND ${Python_Install_Command}
  )

  if(NOT WIN32)
    # --enable-optimizations (PGO): CPython keeps the profile data (*.gcda) and its
    # profile-run-stamp across builds and reuses them. After a new configure (e.g. a
    # moved build directory or changed sources), GCC rejects the stale profile with
    # -Werror=coverage-mismatch. Remove it whenever the configure step runs, so the
    # build step records a new profile.
    ExternalProject_Add_Step(${proj} profile-removal
      COMMAND ${EXTERNAL_MAKE_EXECUTABLE} profile-removal
      WORKING_DIRECTORY <BINARY_DIR>
      DEPENDEES configure
      DEPENDERS build
      USES_TERMINAL 1
    )
  endif()

  # pip packages: the requirements file is only rewritten if the list changed
  # (file(CONFIGURE)), so the pip step only runs again after a change.
  list(JOIN EXTERNAL_PYTHON_PIP_PACKAGES "\n" _python_requirements)
  set(PYTHON_REQUIREMENTS_FILE ${CMAKE_BINARY_DIR}/external/python-requirements.txt)
  file(CONFIGURE OUTPUT ${PYTHON_REQUIREMENTS_FILE} CONTENT "${_python_requirements}\n" @ONLY)
  ExternalProject_Add_Step(${proj} ensurepip
    COMMAND ${EXTERNAL_PYTHON_EXECUTABLE} -m ensurepip --upgrade
    DEPENDEES install
    USES_TERMINAL 1
  )
  ExternalProject_Add_Step(${proj} pip-packages
    COMMAND ${EXTERNAL_PYTHON_EXECUTABLE} -m pip install --upgrade -r ${PYTHON_REQUIREMENTS_FILE}
    DEPENDEES ensurepip
    DEPENDS ${PYTHON_REQUIREMENTS_FILE}
    USES_TERMINAL 1
  )

  set(_python_last_step pip-packages)
  if(APPLE AND EXTERNAL_MACOS_UNIVERSAL)
    # pip installed the wheels of the build machine: add the other architectures
    foreach(_python_arch IN LISTS EXTERNAL_MACOS_SECONDARY_ARCHS)
      ExternalProject_Add_Step(${proj} universal-wheels-${_python_arch}
        COMMAND ${EXTERNAL_PYTHON_EXECUTABLE} -I
          ${EXTERNAL_ROOT_DIR}/script/external_python_universal.py
          --arch ${_python_arch} --min-macos ${EXTERNAL_OSX_DEPLOYMENT_TARGET}
          --stage ${EXTERNAL_BUILD_PREFIX}/${proj}-wheels-${_python_arch}
          --cmake ${CMAKE_COMMAND}
          --merge-script ${EXTERNAL_ROOT_DIR}/script/external_lipo_merge.cmake
        COMMENT "Adding ${_python_arch} to the pip packages of '${proj}'"
        DEPENDEES ${_python_last_step}
        USES_TERMINAL 1
      )
      set(_python_last_step universal-wheels-${_python_arch})
    endforeach()
    unset(_python_arch)
  endif()
  external_add_cleanup_step(${proj} ${_python_last_step})
  unset(_python_last_step)
  unset(_python_env)
  add_to_env(${EXTERNAL_INSTALL_NAME_PYTHON}/lib)
  force_build(${proj})
endmacro()
