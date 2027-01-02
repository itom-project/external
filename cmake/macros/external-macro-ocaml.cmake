# - itom software
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2027, Institut fuer Technische Optik (ITO),
# Universitaet Stuttgart, Germany
#
# This file is part of itom and its software development toolkit (SDK).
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
# OCaml build tools (Linux, macOS)
#
# FFTW generates its codelets with the OCaml program genfft (see external-macro-fftw.cmake),
# which needs OCaml, ocamlbuild, ocamlfind (findlib) and the OCaml library num. If
# ocamlbuild is not found (e.g. the packages ocaml-nox ocamlbuild ocaml-findlib
# libnum-ocaml-dev are not installed), they are built from source by compile_ocaml_tools():
# the targets ocaml-tool, findlib-tool, ocamlbuild-tool and num-tool. They only need a C
# compiler and GNU make (macOS: Xcode's clang and make), take about 3 minutes and are
# installed into the build directory
# (EXTERNAL_OCAML_TOOLS_DIR, i.e. Build/<platform>/ocaml-tools/install), not into
# 3rdParty: they are build tools and not needed by itom (and not part of EXTERNAL_EXPORT).
#
# num: 'ocamlfind install' of findlib 1.9.8 reports the file META.num in the current
# directory (the source directory of num) as already installed package. Therefore num is
# installed without ocamlfind (legacy layout: the libraries in the standard library
# directory), and its META file is written to lib/ocaml/num with the directory of the
# libraries ("^", the standard library).
#
# macOS: the tools are built for the architecture of the build machine only (without the
# flags of a universal build), they only run there. Homebrew's OCaml (brew install ocaml
# ocamlbuild ocaml-findlib ocaml-num) is used instead, if it is installed.
#
# OCaml is configured without zstd (compression of compiled files, not needed here), so
# that it does not link a library of the system or of Homebrew (pkg-config).
#
# Windows (opam) is not affected: see the requirements in README.md.
#

set(EXTERNAL_OCAML_TOOLS_DIR ${EXTERNAL_BUILD_PREFIX}/ocaml-tools/install)
# command prefix with the OCaml tools in front of PATH
set(EXTERNAL_OCAML_TOOLS_ENV ${CMAKE_COMMAND} -E env
  --modify "PATH=path_list_prepend:${EXTERNAL_OCAML_TOOLS_DIR}/bin")

# _external_ocaml_tool(<name> <repository> <tag> DEPENDS <targets> CONFIGURE <cmd>
#                      BUILD <cmd> INSTALL <cmd>)
# one tool, built in its source directory (out-of-source builds are not supported by all
# of them) below Build/<platform>/ocaml-tools/src
function(_external_ocaml_tool name repository tag)
  cmake_parse_arguments(_arg "" "" "DEPENDS;CONFIGURE;BUILD;INSTALL" ${ARGN})
  ExternalProject_Add(
    ${name}-tool
    PREFIX ${EXTERNAL_BUILD_PREFIX}/ocaml-tools
    SOURCE_DIR ${EXTERNAL_BUILD_PREFIX}/ocaml-tools/src/${name}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${name}-tool
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${name}-tool
    INSTALL_DIR ${EXTERNAL_OCAML_TOOLS_DIR}
    GIT_REPOSITORY ${repository}
    GIT_TAG ${tag}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    BUILD_IN_SOURCE 1
    DEPENDS ${_arg_DEPENDS}
    CONFIGURE_COMMAND ${EXTERNAL_OCAML_TOOLS_ENV} ${_arg_CONFIGURE}
    BUILD_COMMAND ${EXTERNAL_OCAML_TOOLS_ENV} ${_arg_BUILD}
    INSTALL_COMMAND ${EXTERNAL_OCAML_TOOLS_ENV} ${_arg_INSTALL}
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    LOG_CONFIGURE 1
    LOG_BUILD 1
    LOG_INSTALL 1
    LOG_OUTPUT_ON_FAILURE 1
  )
endfunction()

macro(compile_ocaml_tools)
  set(_ocaml_dir ${EXTERNAL_OCAML_TOOLS_DIR})
  set(_ocaml_make ${EXTERNAL_MAKE_EXECUTABLE})

  # compiler: byte code and native compiler, without documentation and test tools
  _external_ocaml_tool(ocaml ${EXTERNAL_REPO_OCAML} ${EXTERNAL_VERSION_OCAML}
    CONFIGURE ./configure --prefix=${_ocaml_dir} --disable-ocamldoc --disable-ocamltest
      --without-zstd
    BUILD ${_ocaml_make} -j${EXTERNAL_PARALLEL_JOBS}
    INSTALL ${_ocaml_make} install)

  # ocamlfind: the packages are installed in the standard library directory
  _external_ocaml_tool(findlib ${EXTERNAL_REPO_OCAMLFIND} findlib-${EXTERNAL_VERSION_OCAMLFIND}
    DEPENDS ocaml-tool
    CONFIGURE ./configure -bindir ${_ocaml_dir}/bin -mandir ${_ocaml_dir}/man
      -sitelib ${_ocaml_dir}/lib/ocaml -config ${_ocaml_dir}/etc/findlib.conf
    BUILD ${_ocaml_make} all opt
    INSTALL ${_ocaml_make} install)

  _external_ocaml_tool(ocamlbuild ${EXTERNAL_REPO_OCAMLBUILD} ${EXTERNAL_VERSION_OCAMLBUILD}
    DEPENDS findlib-tool
    CONFIGURE ${_ocaml_make} configure OCAMLBUILD_PREFIX=${_ocaml_dir}
      OCAMLBUILD_BINDIR=${_ocaml_dir}/bin OCAMLBUILD_LIBDIR=${_ocaml_dir}/lib/ocaml
      OCAML_NATIVE=true
    BUILD ${_ocaml_make} -j${EXTERNAL_PARALLEL_JOBS}
    INSTALL ${_ocaml_make} install CHECK_IF_PREINSTALLED=false)

  # num: see above (OCAMLFIND=true: install without ocamlfind, the META file is written by
  # script/ocaml_num_meta.cmake)
  _external_ocaml_tool(num ${EXTERNAL_REPO_OCAML_NUM} v${EXTERNAL_VERSION_OCAML_NUM}
    DEPENDS findlib-tool
    CONFIGURE ${CMAKE_COMMAND} -E echo "num: no configure step"
    BUILD ${_ocaml_make} -C src all
    INSTALL ${_ocaml_make} -C src install OCAMLFIND=true
      COMMAND ${CMAKE_COMMAND} -DSOURCE_META=<SOURCE_DIR>/src/META.num
        -DTARGET_META=${_ocaml_dir}/lib/ocaml/num/META
        -P ${EXTERNAL_ROOT_DIR}/script/ocaml_num_meta.cmake)

  unset(_ocaml_dir)
  unset(_ocaml_make)
endmacro()
