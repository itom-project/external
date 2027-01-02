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
# FFTW fetch
#
# The git repository (github.com/FFTW/fftw3) does not contain the FFT codelets. They are
# generated in the build step of fftw-fetch by script/fftw_generate_codelets.py, which
# builds the OCaml code generator genfft and runs it according to the rules of the FFTW
# Makefile.am files (no autotools or make required). OCaml (ocamlbuild, ocamlfind and the
# package num) is either found on PATH or in the current switch of opam (Windows). Linux:
# if neither is found, OCaml is built from source (compile_ocaml_tools(), see
# external-macro-ocaml.cmake).
#
get_filename_component(EXTERNAL_FFTW_GENERATOR_SCRIPT
  "${CMAKE_CURRENT_LIST_DIR}/../../script/fftw_generate_codelets.py" ABSOLUTE)

macro(fetch_fftw)
  find_program(EXTERNAL_OCAMLBUILD_EXECUTABLE ocamlbuild)
  # Windows: winget adds opam to the PATH of the user, which is only visible in new
  # terminals, therefore also search in the winget package directory.
  file(GLOB _fftw_opam_dirs "$ENV{LOCALAPPDATA}/Microsoft/WinGet/Packages/OCaml.opam_*")
  find_program(EXTERNAL_OPAM_EXECUTABLE opam
    HINTS "$ENV{LOCALAPPDATA}/Microsoft/WinGet/Links" ${_fftw_opam_dirs})
  unset(_fftw_opam_dirs)
  set(_fftw_env "")
  set(_fftw_depends "")
  if(NOT EXTERNAL_OCAMLBUILD_EXECUTABLE AND NOT EXTERNAL_OPAM_EXECUTABLE
     AND UNIX AND NOT APPLE)
    message(STATUS "FFTW: ocamlbuild not found, OCaml ${EXTERNAL_VERSION_OCAML} is built from source to generate the codelets")
    compile_ocaml_tools()
    set(_fftw_env ${EXTERNAL_OCAML_TOOLS_ENV})
    set(_fftw_depends ocamlbuild-tool num-tool)
  elseif(NOT EXTERNAL_OCAMLBUILD_EXECUTABLE AND NOT EXTERNAL_OPAM_EXECUTABLE)
    message(FATAL_ERROR "FFTW: neither ocamlbuild nor opam found. OCaml is required to "
      "generate the FFT codelets (see the requirements in external/README.md), or disable "
      "FFTW with -DEXTERNAL_WITH_FFTW=OFF.")
  endif()
  set(_fftw_opam_arg)
  if(EXTERNAL_OPAM_EXECUTABLE)
    set(_fftw_opam_arg --opam ${EXTERNAL_OPAM_EXECUTABLE})
  endif()

  ExternalProject_Add(
    fftw-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/fftw
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/fftw
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/fftw
    GIT_REPOSITORY ${EXTERNAL_REPO_FFTW}
    GIT_TAG fftw-${EXTERNAL_VERSION_FFTW}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    DEPENDS ${_fftw_depends}
    # GCC/Clang: flags of the AVX2 codelets (see cmake/patches/fftw/fftw-fixes.cmake)
    PATCH_COMMAND ${CMAKE_COMMAND} -DSOURCE_DIR=<SOURCE_DIR>
      -P ${EXTERNAL_ROOT_DIR}/cmake/patches/fftw/fftw-fixes.cmake
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ${_fftw_env} ${Python3_EXECUTABLE} ${EXTERNAL_FFTW_GENERATOR_SCRIPT}
      --source ${EXTERNAL_SOURCE_PREFIX}/fftw ${_fftw_opam_arg} --jobs ${EXTERNAL_PARALLEL_JOBS}
    USES_TERMINAL_BUILD 1
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
  unset(_fftw_opam_arg)
  unset(_fftw_env)
  unset(_fftw_depends)
endmacro()


#
# FFTW compile
#
# FFTW builds one precision per CMake build. The double precision library (fftw3) is
# built by the project itself, the single precision library (fftw3f) by the additional
# steps configure-float, build-float and install-float in the subdirectory 'float' of
# the build directory. The thread functions (fftw_init_threads, ...) are part of the
# libraries (WITH_COMBINED_THREADS), as expected by itom's FindFFTW.cmake. The SIMD
# codelets (x86_64: SSE2, AVX, AVX2) are selected at runtime by FFTW.
#
# FFTW is licensed under the GPL: it is only installed to 3rdParty for plugins that
# use it and is not part of the itom packages.
#
macro(compile_fftw)
  set(proj fftw-host)

  set(_fftw_args
    ${EXTERNAL_CMAKE_COMMON_ARGS}
    -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_DIR_FFTW}
    -DCMAKE_INSTALL_LIBDIR:PATH=lib
    -DBUILD_SHARED_LIBS:BOOL=ON
    -DBUILD_TESTS:BOOL=OFF
    -DDISABLE_FORTRAN:BOOL=ON
    -DENABLE_THREADS:BOOL=ON
    -DWITH_COMBINED_THREADS:BOOL=ON
    -DENABLE_OPENMP:BOOL=OFF
  )
  set(_fftw_simd_x86
    -DENABLE_SSE2:BOOL=ON
    -DENABLE_AVX:BOOL=ON
    -DENABLE_AVX2:BOOL=ON
  )
  if(APPLE)
    # macOS: built for EXTERNAL_MACOS_PRIMARY_ARCH here, the further architectures of a
    # universal build by the steps below (the SIMD options depend on the architecture)
    external_macos_arch_cache_args(_fftw_arch_args ${EXTERNAL_MACOS_PRIMARY_ARCH})
    list(APPEND _fftw_args ${_fftw_arch_args})
    if(EXTERNAL_MACOS_PRIMARY_ARCH STREQUAL "x86_64")
      list(APPEND _fftw_args ${_fftw_simd_x86})
    endif()
  elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(AMD64|x86_64|amd64)$")
    list(APPEND _fftw_args ${_fftw_simd_x86})
  endif()

  # generator of the additional configure step (the same as of the project itself)
  set(_fftw_generator -G ${CMAKE_GENERATOR})
  if(CMAKE_GENERATOR_PLATFORM)
    list(APPEND _fftw_generator -A ${CMAKE_GENERATOR_PLATFORM})
  endif()
  if(CMAKE_GENERATOR_TOOLSET)
    list(APPEND _fftw_generator -T ${CMAKE_GENERATOR_TOOLSET})
  endif()
  if(CMAKE_TOOLCHAIN_FILE)
    list(APPEND _fftw_generator -DCMAKE_TOOLCHAIN_FILE:FILEPATH=${CMAKE_TOOLCHAIN_FILE})
  endif()

  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_FFTW}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/fftw
    DOWNLOAD_COMMAND ""
    DEPENDS fftw-fetch
    CMAKE_ARGS
      ${_fftw_args}
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
  )

  # single precision (fftw3f)
  set(_fftw_float_dir ${EXTERNAL_BUILD_PREFIX}/${proj}/float)
  ExternalProject_Add_Step(${proj} configure-float
    COMMAND ${CMAKE_COMMAND} ${_fftw_generator} ${_fftw_args} -DENABLE_FLOAT:BOOL=ON
            -S ${EXTERNAL_SOURCE_PREFIX}/fftw -B ${_fftw_float_dir}
    DEPENDEES install
    USES_TERMINAL 1
  )
  ExternalProject_Add_Step(${proj} build-float
    COMMAND ${CMAKE_COMMAND} --build ${_fftw_float_dir} --config ${EXTERNAL_BUILD_TYPE}
            --parallel ${EXTERNAL_PARALLEL_JOBS}
    DEPENDEES configure-float
    USES_TERMINAL 1
  )
  ExternalProject_Add_Step(${proj} install-float
    COMMAND ${CMAKE_COMMAND} --install ${_fftw_float_dir} --config ${EXTERNAL_BUILD_TYPE}
    DEPENDEES build-float
    USES_TERMINAL 1
  )

  # macOS universal: double and single precision for every further architecture, in
  # <build>/fftw-host-<arch>(/float), installed into a staging folder and merged with lipo
  set(_fftw_last_steps install-float)
  if(APPLE AND EXTERNAL_MACOS_UNIVERSAL)
    set(_fftw_last_steps "")
    foreach(_fftw_arch IN LISTS EXTERNAL_MACOS_SECONDARY_ARCHS)
      set(_fftw_dir ${EXTERNAL_BUILD_PREFIX}/${proj}-${_fftw_arch})
      set(_fftw_stage ${EXTERNAL_BUILD_PREFIX}/${proj}-${_fftw_arch}-stage)
      external_macos_arch_cache_args(_fftw_arch_args ${_fftw_arch})
      set(_fftw_arch_simd "")
      if(_fftw_arch STREQUAL "x86_64")
        set(_fftw_arch_simd ${_fftw_simd_x86})
      endif()
      # arguments of the primary architecture are replaced (later -D arguments win)
      set(_fftw_depends install-float)
      foreach(_fftw_variant IN ITEMS double float)
        set(_fftw_variant_dir ${_fftw_dir})
        set(_fftw_variant_args "")
        if(_fftw_variant STREQUAL "float")
          set(_fftw_variant_dir ${_fftw_dir}/float)
          set(_fftw_variant_args -DENABLE_FLOAT:BOOL=ON)
        endif()
        set(_fftw_first_command "")
        if(_fftw_variant STREQUAL "double")
          set(_fftw_first_command COMMAND ${CMAKE_COMMAND} -E rm -rf ${_fftw_dir} ${_fftw_stage})
        endif()
        ExternalProject_Add_Step(${proj} build-${_fftw_variant}-${_fftw_arch}
          ${_fftw_first_command}
          COMMAND ${CMAKE_COMMAND} ${_fftw_generator} ${_fftw_args} ${_fftw_arch_args}
                  ${_fftw_arch_simd} ${_fftw_variant_args}
                  -S ${EXTERNAL_SOURCE_PREFIX}/fftw -B ${_fftw_variant_dir}
          COMMAND ${CMAKE_COMMAND} --build ${_fftw_variant_dir} --config ${EXTERNAL_BUILD_TYPE}
                  --parallel ${EXTERNAL_PARALLEL_JOBS}
          COMMAND ${CMAKE_COMMAND} -E env DESTDIR=${_fftw_stage}
                  ${CMAKE_COMMAND} --install ${_fftw_variant_dir} --config ${EXTERNAL_BUILD_TYPE}
          COMMENT "Building '${proj}' (${_fftw_variant}) for ${_fftw_arch}"
          DEPENDEES ${_fftw_depends}
          USES_TERMINAL 1
        )
        set(_fftw_depends build-${_fftw_variant}-${_fftw_arch})
      endforeach()
      external_add_macos_merge_step(${proj} ${_fftw_arch} ${_fftw_stage} ${_fftw_depends})
      list(APPEND _fftw_last_steps merge-${_fftw_arch})
    endforeach()
    unset(_fftw_arch)
    unset(_fftw_dir)
    unset(_fftw_stage)
    unset(_fftw_arch_simd)
    unset(_fftw_depends)
    unset(_fftw_variant)
    unset(_fftw_variant_dir)
    unset(_fftw_variant_args)
    unset(_fftw_first_command)
  endif()

  external_add_cleanup_step(${proj} ${_fftw_last_steps})
  add_to_env(${EXTERNAL_INSTALL_NAME_FFTW}/lib)
  force_build(${proj})
  unset(_fftw_args)
  unset(_fftw_generator)
  unset(_fftw_float_dir)
  unset(_fftw_simd_x86)
  unset(_fftw_arch_args)
  unset(_fftw_last_steps)
endmacro()
