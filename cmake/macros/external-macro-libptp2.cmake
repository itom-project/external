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

#
# libptp2 fetch
#
# The repository has no tags, therefore a commit is checked out (no shallow clone).
#
macro(fetch_libptp2)
  ExternalProject_Add(
    libptp2-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/libptp2
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/libptp2
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/libptp2
    GIT_REPOSITORY ${EXTERNAL_REPO_LIBPTP2}
    GIT_TAG ${EXTERNAL_TAG_LIBPTP2}
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    PATCH_COMMAND ${CMAKE_COMMAND} -DSOURCE_DIR=<SOURCE_DIR>
      -P ${EXTERNAL_ROOT_DIR}/cmake/patches/libptp2/libptp2-fixes.cmake
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()


#
# libptp2 compile
#
# libptp2 is licensed under the GPL: it is only used by plugins that are licensed under
# the GPL, too (DslrRemote2).
#
macro(compile_libptp2)
  set(proj libptp2-host)

  set(_libptp2_args
    ${EXTERNAL_CMAKE_COMMON_ARGS}
    -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_LIBPTP2}
  )

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_LIBPTP2}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/libptp2
    DOWNLOAD_COMMAND ""
    DEPENDS libptp2-fetch
    CMAKE_CACHE_ARGS
      ${EXTERNAL_CMAKE_COMMON_CACHE_ARGS}
    CMAKE_ARGS
      ${_libptp2_args}
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
  )

  # Windows: plugins free memory that was allocated by libptp2, therefore both have to
  # use the same C runtime. Debug builds need the Debug library (libptp2d), which is
  # built in the subdirectory 'debug' and installed into the same prefix.
  if(WIN32 AND NOT EXTERNAL_BUILD_TYPE STREQUAL "Debug")
    set(_libptp2_generator -G ${CMAKE_GENERATOR})
    if(CMAKE_GENERATOR_PLATFORM)
      list(APPEND _libptp2_generator -A ${CMAKE_GENERATOR_PLATFORM})
    endif()
    if(CMAKE_GENERATOR_TOOLSET)
      list(APPEND _libptp2_generator -T ${CMAKE_GENERATOR_TOOLSET})
    endif()
    set(_libptp2_debug_dir ${EXTERNAL_BUILD_PREFIX}/${proj}/debug)
    ExternalProject_Add_Step(${proj} configure-debug
      COMMAND ${CMAKE_COMMAND} ${_libptp2_generator} ${_libptp2_args}
              -DCMAKE_BUILD_TYPE:STRING=Debug
              -S ${EXTERNAL_SOURCE_PREFIX}/libptp2 -B ${_libptp2_debug_dir}
      DEPENDEES install
      USES_TERMINAL 1
    )
    ExternalProject_Add_Step(${proj} build-debug
      COMMAND ${CMAKE_COMMAND} --build ${_libptp2_debug_dir} --config Debug
              --parallel ${EXTERNAL_PARALLEL_JOBS}
      DEPENDEES configure-debug
      USES_TERMINAL 1
    )
    ExternalProject_Add_Step(${proj} install-debug
      COMMAND ${CMAKE_COMMAND} --install ${_libptp2_debug_dir} --config Debug
      DEPENDEES build-debug
      USES_TERMINAL 1
    )
    external_add_cleanup_step(${proj} install-debug)
    unset(_libptp2_generator)
    unset(_libptp2_debug_dir)
  else()
    external_add_cleanup_step(${proj})
  endif()
  add_to_env(${EXTERNAL_INSTALL_NAME_LIBPTP2}/lib)
  force_build(${proj})
  unset(_libptp2_args)
endmacro()
