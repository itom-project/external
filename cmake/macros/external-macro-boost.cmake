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
# Boost fetch
#
macro(fetch_boost)
  ExternalProject_Add(
    boost-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/boost
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/boost
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/boost
    GIT_REPOSITORY ${EXTERNAL_REPO_BOOST}
    GIT_TAG boost-${EXTERNAL_VERSION_BOOST}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()

#
# Strip any PATH/INCLUDE/LIB entry rooted under exclude_root from the named
# environment variable and return the filtered value in out_var. Used to keep
# an installed MSYS2 (not needed by any external, but often on PATH) from leaking
# its MinGW headers/libs/tools into boost's own bootstrap.bat/b2 subprocess,
# without touching the real environment.
#
function(_strip_root_from_env_var envvar_name exclude_root out_var)
  set(_raw "$ENV{${envvar_name}}")
  file(TO_CMAKE_PATH "${exclude_root}" _root_cmake)
  string(TOLOWER "${_root_cmake}" _root_lower)
  set(_result "")
  foreach(_entry IN LISTS _raw)
    if(NOT _entry STREQUAL "")
      file(TO_CMAKE_PATH "${_entry}" _entry_cmake)
      string(TOLOWER "${_entry_cmake}" _entry_lower)
      string(FIND "${_entry_lower}" "${_root_lower}" _pos)
      if(_pos EQUAL -1)
        # Keep the forward-slash form: ExternalProject's LOG_CONFIGURE/LOG_BUILD
        # writes this command into a generated .cmake script as a quoted string,
        # and raw Windows backslashes (e.g. "\P", "\M") are parsed as invalid
        # escape sequences there. Windows resolves PATH/INCLUDE/LIB fine with '/'.
        list(APPEND _result "${_entry_cmake}")
      endif()
    endif()
  endforeach()
  list(JOIN _result ";" _joined)
  set(${out_var} "${_joined}" PARENT_SCOPE)
endfunction()

#
# Boost compile
#
macro(compile_boost)
  set(proj boost-host)

  # Boost Bootstrap Configuration
  set( Boost_Bootstrap_Command )
  if( UNIX )
    # No environment wrapper: the MSYS2 filtering below is Windows only. On UNIX,
    # file(TO_CMAKE_PATH) splits PATH at ':' into a CMake list, which would turn
    # "cmake -E env PATH=..." into several arguments and execute a PATH directory.
    set( Boost_Bootstrap_Command ${EXTERNAL_SOURCE_PREFIX}/boost/bootstrap.sh )
    set( Boost_b2_Command ${EXTERNAL_SOURCE_PREFIX}/boost/b2 )
  else()
    if( WIN32 )
      if(NOT DEFINED EXTERNAL_MSYS2_ROOT)
        set(EXTERNAL_MSYS2_ROOT "C:/msys64")
      endif()
      _strip_root_from_env_var(PATH "${EXTERNAL_MSYS2_ROOT}" BOOST_BUILD_ENV_PATH)
      _strip_root_from_env_var(INCLUDE "${EXTERNAL_MSYS2_ROOT}" BOOST_BUILD_ENV_INCLUDE)
      _strip_root_from_env_var(LIB "${EXTERNAL_MSYS2_ROOT}" BOOST_BUILD_ENV_LIB)

      set(_boost_env_common "set \"NoDefaultCurrentDirectoryInExePath=\"\r\nset \"PATH=${BOOST_BUILD_ENV_PATH}\"\r\nset \"INCLUDE=${BOOST_BUILD_ENV_INCLUDE}\"\r\nset \"LIB=${BOOST_BUILD_ENV_LIB}\"\r\n")

      set(_boost_bootstrap_env_bat "${CMAKE_BINARY_DIR}/external/boost-bootstrap-env.bat")
      file(WRITE "${_boost_bootstrap_env_bat}"
"@echo off\r\n${_boost_env_common}cd /d \"${EXTERNAL_SOURCE_PREFIX}/boost\"\r\ncall bootstrap.bat %*\r\nexit /b %ERRORLEVEL%\r\n"
      )

      set(_boost_b2_env_bat "${CMAKE_BINARY_DIR}/external/boost-b2-env.bat")
      file(WRITE "${_boost_b2_env_bat}"
"@echo off\r\n${_boost_env_common}call \"${EXTERNAL_SOURCE_PREFIX}/boost/b2.exe\" %*\r\nexit /b %ERRORLEVEL%\r\n"
      )

      set( Boost_Bootstrap_Command cmd /c "${_boost_bootstrap_env_bat}" )
      set( Boost_b2_Command cmd /c "${_boost_b2_env_bat}" )
    endif()
  endif()

  string(TOLOWER "${CMAKE_BUILD_TYPE}" BOOST_CMAKE_BUILD_TYPE)
  if(BOOST_CMAKE_BUILD_TYPE STREQUAL "debug")
    set(BOOST_VARIANT "debug")
  else()
    set(BOOST_VARIANT "release")
  endif()

  # Windows: Debug builds of PCL and itom need the Debug libraries (mt-gd), too.
  if(EXTERNAL_BUILD_DEBUG_LIBS)
    set(BOOST_VARIANT "debug,release")
  endif()

  if( WIN32 )
    # Define your Python paths
    set(PYTHON_ROOT "C:/Python/Python313")
    set(USER_JAM_PATH "${CMAKE_BINARY_DIR}/external/user-config.jam")

    # Generate the jam file content
    # Note: Using file(WRITE) to create the file at configure time
    file(WRITE ${USER_JAM_PATH}
    "using python : 3.13
      : ${PYTHON_ROOT}/python.exe
      : ${PYTHON_ROOT}/include
      : ${PYTHON_ROOT}/libs ;"
    )

    # Derive the Boost toolset from the active MSVC toolset instead of
    # hardcoding one Visual Studio version (e.g. 143 -> vc143 / msvc-14.3
    # for VS 2022, 145 -> vc145 / msvc-14.5 for VS 2026).
    if(MSVC_TOOLSET_VERSION)
      set(BOOST_MSVC_TOOLSET_VERSION "${MSVC_TOOLSET_VERSION}")
    else()
      set(BOOST_MSVC_TOOLSET_VERSION "143")
    endif()
    string(SUBSTRING "${BOOST_MSVC_TOOLSET_VERSION}" 0 2 _boost_msvc_major)
    string(SUBSTRING "${BOOST_MSVC_TOOLSET_VERSION}" 2 1 _boost_msvc_minor)
    set(BOOST_BOOTSTRAP_TOOLSET "vc${BOOST_MSVC_TOOLSET_VERSION}")
    set(BOOST_B2_TOOLSET "msvc-${_boost_msvc_major}.${_boost_msvc_minor}")
    message(STATUS "Boost: using toolset ${BOOST_B2_TOOLSET} (bootstrap ${BOOST_BOOTSTRAP_TOOLSET})")

    # Set up arguments for bootstrap.bat
    set(BOOST_CONFIG_ARGS "${BOOST_BOOTSTRAP_TOOLSET}" "--prefix=${EXTERNAL_INSTALL_DIR_BOOST}")
    if(EXTERNAL_BOOST_MODULES)
      string(REPLACE ";" "," BOOST_MODULES_STRING "${EXTERNAL_BOOST_MODULES}")
      list(APPEND BOOST_CONFIG_ARGS "--with-libraries=${BOOST_MODULES_STRING}")
    endif()

    set(BOOST_B2_ARGS
      "install"
      "--prefix=${EXTERNAL_INSTALL_DIR_BOOST}"
      # "--user-config=${USER_JAM_PATH}" is intentionally not passed (as before)
      "toolset=${BOOST_B2_TOOLSET}"
      "architecture=x86"
      "address-model=64"
      "threading=multi"
      "link=shared"
      "variant=${BOOST_VARIANT}"
      "--without-mpi"
      "--without-graph_parallel"
      "-j${EXTERNAL_PARALLEL_JOBS}"
    )
  else( WIN32 )
    if(CMAKE_CXX_COMPILER_ID MATCHES "Clang")
      set(BOOST_TOOLSET clang)
    else()
      set(BOOST_TOOLSET gcc)
    endif()

    # bootstrap.sh: build b2 and restrict the build to the required libraries
    # (comma separated, no blanks). b2 expects library names (folders in libs/),
    # not the find_package(Boost) component names: e.g. the component log_setup
    # is part of the library log. Boost.System is header-only (its stub library
    # was removed in Boost 1.89), so it must not be requested as a library.
    set(BOOST_BUILD_COMPONENTS "")
    foreach(_comp IN LISTS EXTERNAL_BOOST_FIND_COMPONENTS)
      if(_comp STREQUAL "system")
        continue()
      elseif(_comp STREQUAL "log_setup")
        set(_comp log)
      elseif(_comp MATCHES "^(unit_test_framework|prg_exec_monitor|test_exec_monitor)$")
        set(_comp test)
      elseif(_comp MATCHES "^math_")
        set(_comp math)
      elseif(_comp MATCHES "^stacktrace_")
        set(_comp stacktrace)
      elseif(_comp MATCHES "^(python|numpy)[0-9]*$")
        set(_comp python)
      endif()
      list(APPEND BOOST_BUILD_COMPONENTS ${_comp})
    endforeach()
    list(REMOVE_DUPLICATES BOOST_BUILD_COMPONENTS)
    list(JOIN BOOST_BUILD_COMPONENTS "," BOOST_BUILD_LIBRARIES)

    # ARM (e.g. Raspberry Pi, Jetson): without architecture=arm, b2 passes -m64 for
    # address-model=64, which aarch64 compilers do not know
    set(BOOST_ARCH_ARGS "address-model=64")
    if(APPLE)
      # macOS: universal in one build with the -arch flags of all architectures (b2 adds
      # no -arch or -m64 without architecture and address-model)
      set(_boost_flags "${EXTERNAL_MACOS_ARCH_FLAGS} ${EXTERNAL_MACOS_MIN_FLAG}")
      set(BOOST_ARCH_ARGS
        "cflags=${_boost_flags}" "cxxflags=${_boost_flags}" "linkflags=${_boost_flags}")
      unset(_boost_flags)
    elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|AARCH64|ARM64)$")
      list(INSERT BOOST_ARCH_ARGS 0 "architecture=arm")
    endif()
    # Linux: b2 sets no RUNPATH, so e.g. libboost_log would only find libboost_thread
    # with LD_LIBRARY_PATH. The step 'relocate' makes the absolute rpath relative ($ORIGIN).
    if(NOT APPLE)
      list(APPEND BOOST_ARCH_ARGS "linkflags=-Wl,-rpath,${EXTERNAL_INSTALL_DIR_BOOST}/lib")
    endif()

    set(BOOST_CONFIG_ARGS
      "--with-toolset=${BOOST_TOOLSET}"
      "--prefix=${EXTERNAL_INSTALL_DIR_BOOST}")
    if(BOOST_BUILD_LIBRARIES)
      list(APPEND BOOST_CONFIG_ARGS "--with-libraries=${BOOST_BUILD_LIBRARIES}")
    endif()

    set(BOOST_B2_ARGS
      "install"
      "--prefix=${EXTERNAL_INSTALL_DIR_BOOST}"
      "toolset=${BOOST_TOOLSET}"
      ${BOOST_ARCH_ARGS}
      "threading=multi"
      "link=shared"
      "variant=${BOOST_VARIANT}"
      "-j${EXTERNAL_PARALLEL_JOBS}"
    )
  endif( WIN32 )

ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_BOOST}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/boost
    DOWNLOAD_COMMAND ""
    # The build directory is platform specific, the sources are shared. bootstrap and
    # b2 must run in the source directory (Jamroot, project-config.jam); b2 writes its
    # intermediate files to --build-dir instead of <source>/bin.v2.
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    DEPENDS boost-fetch
    CONFIGURE_COMMAND ${CMAKE_COMMAND} -E chdir <SOURCE_DIR>
      ${Boost_Bootstrap_Command} ${BOOST_CONFIG_ARGS}
    BUILD_COMMAND ${EXTERNAL_MACOS_UNIVERSAL_ENV} ${CMAKE_COMMAND} -E chdir <SOURCE_DIR>
      ${Boost_b2_Command} ${BOOST_B2_ARGS} --build-dir=<BINARY_DIR>
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
    LOG_BUILD 1
    LOG_CONFIGURE 1
  )

  external_add_cleanup_step(${proj})
  add_to_env(${EXTERNAL_INSTALL_NAME_BOOST}/lib)
endmacro()
