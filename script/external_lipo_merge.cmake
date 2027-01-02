# - itom software
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2026, Institut fuer Technische Optik (ITO),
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

# macOS universal builds: merges the installation of an external that was built for the
# architecture ARCH (in the staging folder STAGE_DIR) into its installation INSTALL_DIR,
# which was built for PRIMARY_ARCH (see external_add_macos_arch_steps in
# cmake/external_macros.cmake). Every file of STAGE_DIR is handled like this:
#
# - Mach-O files (executables, libraries, bundles) and static libraries: combined with
#   lipo -create into a universal file, unless the installed file already contains ARCH
#   (e.g. a file that was already universal),
# - files that do not exist in INSTALL_DIR (and symbolic links): copied,
# - files with the same content: kept,
# - headers (.h, .hh, .hpp, .hxx, .inc) with different content, e.g. generated
#   configuration headers with the size of long double or the SIMD features: replaced by
#   a header that contains both versions, selected with #if by the architecture,
# - other files with different content (e.g. *.cmake or *.pc files with architecture
#   dependent flags): the file of PRIMARY_ARCH is kept, the difference is reported.
#
# The script can be run again: files that already contain ARCH and headers that are
# already merged are kept.
#
# Usage: cmake -DINSTALL_DIR=<installation> -DSTAGE_DIR=<installation of ARCH>
#              -DARCH=<x86_64|arm64> -DPRIMARY_ARCH=<arm64|x86_64> -P <this file>

cmake_minimum_required(VERSION 3.21)

foreach(_var INSTALL_DIR STAGE_DIR ARCH PRIMARY_ARCH)
  if(NOT ${_var})
    message(FATAL_ERROR "external_lipo_merge: ${_var} is required.")
  endif()
endforeach()
if(NOT IS_DIRECTORY "${STAGE_DIR}")
  message(FATAL_ERROR "external_lipo_merge: the installation of ${ARCH} (${STAGE_DIR}) does not exist.")
endif()
if(NOT IS_DIRECTORY "${INSTALL_DIR}")
  message(FATAL_ERROR "external_lipo_merge: the installation ${INSTALL_DIR} does not exist.")
endif()

find_program(_lipo lipo REQUIRED)

# predefined macro of the compiler for an architecture
function(_arch_macro arch out_var)
  if(arch STREQUAL "arm64")
    set(${out_var} "defined(__arm64__) || defined(__aarch64__)" PARENT_SCOPE)
  elseif(arch STREQUAL "x86_64")
    set(${out_var} "defined(__x86_64__)" PARENT_SCOPE)
  else()
    message(FATAL_ERROR "external_lipo_merge: unknown architecture ${arch}")
  endif()
endfunction()

# TRUE if <file> is a Mach-O file (thin or fat) or a static library
function(_is_binary file out_var)
  file(READ "${file}" _magic LIMIT 8 HEX)
  if(_magic MATCHES "^(cffaedfe|cefaedfe|feedfacf|feedface|cafebabe|cafebabf)"
     OR _magic STREQUAL "213c617263683e0a")
    set(${out_var} TRUE PARENT_SCOPE)
  else()
    set(${out_var} FALSE PARENT_SCOPE)
  endif()
endfunction()

# architectures of a Mach-O file or static library (empty if lipo does not know it)
function(_archs file out_var)
  execute_process(COMMAND "${_lipo}" -archs "${file}"
    OUTPUT_VARIABLE _out ERROR_QUIET OUTPUT_STRIP_TRAILING_WHITESPACE RESULT_VARIABLE _res)
  if(NOT _res EQUAL 0)
    set(_out "")
  endif()
  separate_arguments(_out UNIX_COMMAND "${_out}")
  set(${out_var} ${_out} PARENT_SCOPE)
endfunction()

_arch_macro(${PRIMARY_ARCH} _primary_macro)
_arch_macro(${ARCH} _arch_macro)
set(_marker "itom external build: universal header")

file(GLOB_RECURSE _files LIST_DIRECTORIES false RELATIVE "${STAGE_DIR}" "${STAGE_DIR}/*")
set(_lipo_count 0)
set(_copy_count 0)
set(_header_count 0)
set(_kept "")
foreach(_rel IN LISTS _files)
  set(_src "${STAGE_DIR}/${_rel}")
  set(_dst "${INSTALL_DIR}/${_rel}")

  if(NOT EXISTS "${_dst}" AND NOT IS_SYMLINK "${_dst}")
    get_filename_component(_dst_dir "${_dst}" DIRECTORY)
    file(MAKE_DIRECTORY "${_dst_dir}")
    if(IS_SYMLINK "${_src}")
      file(READ_SYMLINK "${_src}" _link)
      file(CREATE_LINK "${_link}" "${_dst}" SYMBOLIC)
    else()
      file(COPY "${_src}" DESTINATION "${_dst_dir}")
    endif()
    math(EXPR _copy_count "${_copy_count} + 1")
    continue()
  endif()
  if(IS_SYMLINK "${_src}" OR IS_SYMLINK "${_dst}")
    continue()
  endif()

  _is_binary("${_src}" _src_binary)
  if(_src_binary)
    _archs("${_dst}" _dst_archs)
    if(ARCH IN_LIST _dst_archs)
      continue()
    endif()
    if(NOT _dst_archs)
      message(WARNING "external_lipo_merge: ${_dst} is no Mach-O file, kept (${ARCH} version not merged)")
      continue()
    endif()
    set(_tmp "${_dst}.lipo-tmp")
    execute_process(COMMAND "${_lipo}" -create "${_dst}" "${_src}" -output "${_tmp}"
      RESULT_VARIABLE _res ERROR_VARIABLE _err)
    if(NOT _res EQUAL 0)
      file(REMOVE "${_tmp}")
      message(FATAL_ERROR "external_lipo_merge: lipo -create ${_dst} ${_src} failed: ${_err}")
    endif()
    # cp onto the existing file keeps its permissions
    execute_process(COMMAND cp "${_tmp}" "${_dst}" RESULT_VARIABLE _res)
    file(REMOVE "${_tmp}")
    if(NOT _res EQUAL 0)
      message(FATAL_ERROR "external_lipo_merge: replacing ${_dst} failed.")
    endif()
    math(EXPR _lipo_count "${_lipo_count} + 1")
    continue()
  endif()

  file(SHA256 "${_src}" _src_hash)
  file(SHA256 "${_dst}" _dst_hash)
  if(_src_hash STREQUAL _dst_hash)
    continue()
  endif()

  if(_rel MATCHES "\\.(h|hh|hpp|hxx|inc)$")
    file(READ "${_dst}" _dst_content)
    string(FIND "${_dst_content}" "${_marker}" _pos)
    if(NOT _pos EQUAL -1)
      continue()
    endif()
    file(READ "${_src}" _src_content)
    file(WRITE "${_dst}"
      "/* ${_marker} (${PRIMARY_ARCH} and ${ARCH}), see script/external_lipo_merge.cmake */\n"
      "#if ${_primary_macro}\n"
      "${_dst_content}\n"
      "#elif ${_arch_macro}\n"
      "${_src_content}\n"
      "#else\n"
      "#error \"unsupported architecture\"\n"
      "#endif\n")
    math(EXPR _header_count "${_header_count} + 1")
    continue()
  endif()

  list(APPEND _kept "${_rel}")
endforeach()

message(STATUS "external_lipo_merge: ${INSTALL_DIR}: ${_lipo_count} binaries combined (${PRIMARY_ARCH}, ${ARCH}), "
  "${_header_count} headers merged, ${_copy_count} files of ${ARCH} added")
if(_kept)
  list(JOIN _kept "\n  " _kept_text)
  message(STATUS "external_lipo_merge: different files, the ${PRIMARY_ARCH} version is kept:\n  ${_kept_text}")
endif()
