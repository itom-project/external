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

# OpenSSL (Apache 2.0), macOS only: the ssl and hashlib modules of Python. Linux uses the
# OpenSSL of the system, Windows the one of the CPython build. OpenSSL is configured with
# Perl for one target (darwin64-arm64-cc, darwin64-x86_64-cc) and selects its assembler
# code per architecture, therefore the primary architecture is built in the binary
# directory and every further architecture in <build>/openssl-host-<arch>, installed into
# a staging folder (DESTDIR) and merged with lipo (external_add_macos_merge_step).

macro(fetch_openssl)
  ExternalProject_Add(
    openssl-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/openssl
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/openssl
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/openssl
    GIT_REPOSITORY ${EXTERNAL_REPO_OPENSSL}
    GIT_TAG openssl-${EXTERNAL_VERSION_OPENSSL}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
  )
endmacro()

macro(compile_openssl)
  set(proj openssl-host)
  find_program(EXTERNAL_PERL_EXECUTABLE NAMES perl REQUIRED)
  set(_openssl_src ${EXTERNAL_SOURCE_PREFIX}/openssl)
  # Configure <target> <options>: the target sets -arch, the deployment target is added
  # as compiler flag (also taken from MACOSX_DEPLOYMENT_TARGET of EXTERNAL_MACOS_UNIVERSAL_ENV)
  set(_openssl_options
    shared no-tests no-docs
    --prefix=${EXTERNAL_INSTALL_DIR_OPENSSL}
    --openssldir=${EXTERNAL_INSTALL_DIR_OPENSSL}/ssl
    --libdir=lib
    ${EXTERNAL_MACOS_MIN_FLAG}
  )
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_OPENSSL}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${_openssl_src}
    DOWNLOAD_COMMAND ""
    DEPENDS openssl-fetch
    CONFIGURE_COMMAND ${EXTERNAL_MACOS_UNIVERSAL_ENV} ${EXTERNAL_PERL_EXECUTABLE}
      ${_openssl_src}/Configure darwin64-${EXTERNAL_MACOS_PRIMARY_ARCH}-cc ${_openssl_options}
    BUILD_COMMAND ${EXTERNAL_MACOS_UNIVERSAL_ENV}
      ${EXTERNAL_MAKE_EXECUTABLE} -j${EXTERNAL_PARALLEL_JOBS}
    INSTALL_COMMAND ${EXTERNAL_MAKE_EXECUTABLE} install_sw install_ssldirs
  )
  foreach(_openssl_arch IN LISTS EXTERNAL_MACOS_SECONDARY_ARCHS)
    if(NOT EXTERNAL_MACOS_UNIVERSAL)
      break()
    endif()
    set(_openssl_dir ${EXTERNAL_BUILD_PREFIX}/${proj}-${_openssl_arch})
    set(_openssl_stage ${EXTERNAL_BUILD_PREFIX}/${proj}-${_openssl_arch}-stage)
    ExternalProject_Add_Step(${proj} build-${_openssl_arch}
      COMMAND ${CMAKE_COMMAND} -E rm -rf ${_openssl_dir} ${_openssl_stage}
      COMMAND ${CMAKE_COMMAND} -E make_directory ${_openssl_dir}
      COMMAND ${CMAKE_COMMAND} -E chdir ${_openssl_dir} ${EXTERNAL_MACOS_UNIVERSAL_ENV} ${EXTERNAL_PERL_EXECUTABLE}
        ${_openssl_src}/Configure darwin64-${_openssl_arch}-cc ${_openssl_options}
      COMMAND ${CMAKE_COMMAND} -E chdir ${_openssl_dir} ${EXTERNAL_MACOS_UNIVERSAL_ENV}
        ${EXTERNAL_MAKE_EXECUTABLE} -j${EXTERNAL_PARALLEL_JOBS}
      COMMAND ${CMAKE_COMMAND} -E chdir ${_openssl_dir} ${EXTERNAL_MAKE_EXECUTABLE} install_sw install_ssldirs DESTDIR=${_openssl_stage}
      WORKING_DIRECTORY ${EXTERNAL_BUILD_PREFIX}
      COMMENT "Building '${proj}' for ${_openssl_arch}"
      DEPENDEES install
      USES_TERMINAL 1
    )
    external_add_macos_merge_step(${proj} ${_openssl_arch} ${_openssl_stage}
      build-${_openssl_arch})
  endforeach()
  external_add_cleanup_step(${proj} ${EXTERNAL_MACOS_ARCH_STEPS})
  add_to_env(${EXTERNAL_INSTALL_NAME_OPENSSL}/lib)
  force_build(${proj})
  unset(_openssl_arch)
  unset(_openssl_dir)
  unset(_openssl_stage)
  unset(_openssl_options)
  unset(_openssl_src)
endmacro()
