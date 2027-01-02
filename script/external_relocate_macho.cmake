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

# macOS: makes the Mach-O files (libraries, executables, Python extension modules) of the
# installed externals (3rdParty/<platform>) relocatable, so that the folder can be moved
# or downloaded by other developers (external_export.cmake calls it before packing):
#
# - install name (LC_ID_DYLIB) in the install prefix: @rpath/<file name>, e.g.
#     /Users/me/itomProject/3rdParty/macOS14universal/ffmpeg-5.1.4/lib/libavcodec.59.dylib
#   becomes @rpath/libavcodec.59.dylib. Libraries (e.g. of itom) that are linked against it
#   later get an rpath to its folder from CMake.
# - dependencies (LC_LOAD_DYLIB, ...) in the install prefix: relative to the file, e.g.
#   @loader_path/../../ffmpeg-5.1.4/lib/libavcodec.59.dylib in opencv-5.1.0/lib.
# - rpaths (LC_RPATH) in the install prefix: relative to the file (@loader_path/...).
#
# Changed files are signed again (ad hoc): install_name_tool invalidates the signature, and
# arm64 code must be signed. Dependencies and rpaths outside the install prefix and the
# system (/usr/lib, /System) are reported (e.g. a library of Homebrew, which does not
# exist on other computers); with -DSTRICT=ON the script then fails.
#
# Usage: cmake -DINSTALL_PREFIX=<itomProject>/3rdParty/<platform> [-DSTRICT=ON]
#              [-DDRY_RUN=ON] -P <this file>

cmake_minimum_required(VERSION 3.21)

if(NOT INSTALL_PREFIX OR NOT IS_DIRECTORY "${INSTALL_PREFIX}")
  message(FATAL_ERROR "external_relocate_macho: INSTALL_PREFIX ('${INSTALL_PREFIX}') must be an existing folder.")
endif()
get_filename_component(_prefix "${INSTALL_PREFIX}" ABSOLUTE)
get_filename_component(_prefix_real "${INSTALL_PREFIX}" REALPATH)

find_program(_otool otool REQUIRED)
find_program(_install_name_tool install_name_tool REQUIRED)
find_program(_codesign codesign REQUIRED)
find_program(_lipo lipo REQUIRED)

# <path> in the install prefix? Returns the path with the prefix of the file system
# (the build machine may have used the real path, e.g. /private/var/... for /var/...)
function(_in_prefix path out_var)
  foreach(_p IN ITEMS "${_prefix}" "${_prefix_real}")
    string(FIND "${path}/" "${_p}/" _pos)
    if(_pos EQUAL 0)
      string(LENGTH "${_p}" _len)
      string(SUBSTRING "${path}" ${_len} -1 _rest)
      set(${out_var} "${_prefix}${_rest}" PARENT_SCOPE)
      return()
    endif()
  endforeach()
  set(${out_var} "" PARENT_SCOPE)
endfunction()

# path relative to <dir> as @loader_path/...
function(_loader_path dir target out_var)
  file(RELATIVE_PATH _rel "${dir}" "${target}")
  if(_rel STREQUAL "")
    set(${out_var} "@loader_path" PARENT_SCOPE)
  else()
    set(${out_var} "@loader_path/${_rel}" PARENT_SCOPE)
  endif()
endfunction()

file(GLOB_RECURSE _files LIST_DIRECTORIES false "${_prefix}/*")
set(_changed 0)
set(_checked 0)
set(_foreign "")
foreach(_file IN LISTS _files)
  if(IS_SYMLINK "${_file}")
    continue()
  endif()
  file(READ "${_file}" _magic LIMIT 4 HEX)
  if(NOT _magic MATCHES "^(cffaedfe|cefaedfe|cafebabe|cafebabf)$")
    continue()
  endif()
  set(_otool_args -l)
  if(_magic MATCHES "^cafebab")
    # universal file: the load commands of all architectures are the same, read the first
    execute_process(COMMAND "${_lipo}" -archs "${_file}" OUTPUT_VARIABLE _archs
      OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET)
    separate_arguments(_archs UNIX_COMMAND "${_archs}")
    if(NOT _archs)
      continue() # e.g. a Java class file (also starts with cafebabe)
    endif()
    list(GET _archs 0 _arch)
    set(_otool_args -arch ${_arch} -l)
  endif()
  execute_process(COMMAND "${_otool}" ${_otool_args} "${_file}"
    OUTPUT_VARIABLE _lc RESULT_VARIABLE _res ERROR_QUIET)
  if(NOT _res EQUAL 0)
    continue()
  endif()
  math(EXPR _checked "${_checked} + 1")
  get_filename_component(_dir "${_file}" DIRECTORY)
  file(RELATIVE_PATH _file_rel "${_prefix}" "${_file}")

  set(_args "")
  # install name
  string(REGEX MATCH "cmd LC_ID_DYLIB\n[^\n]*\n *name ([^\n]*) \\(offset" _m "${_lc}")
  if(_m)
    set(_id "${CMAKE_MATCH_1}")
    _in_prefix("${_id}" _id_local)
    if(_id_local)
      get_filename_component(_name "${_id}" NAME)
      list(APPEND _args -id "@rpath/${_name}")
    endif()
  endif()
  # dependencies
  string(REGEX MATCHALL
    "cmd LC_(LOAD|LOAD_WEAK|REEXPORT|LOAD_UPWARD|LAZY_LOAD)_DYLIB\n[^\n]*\n *name [^\n]*"
    _deps "${_lc}")
  foreach(_d IN LISTS _deps)
    string(REGEX REPLACE ".*name (.*) \\(offset.*" "\\1" _d "${_d}")
    _in_prefix("${_d}" _d_local)
    if(_d_local)
      _loader_path("${_dir}" "${_d_local}" _new)
      list(APPEND _args -change "${_d}" "${_new}")
    elseif(NOT _d MATCHES "^(@|/usr/lib/|/System/)")
      list(APPEND _foreign "${_file_rel}: ${_d}")
    endif()
  endforeach()
  # rpaths
  string(REGEX MATCHALL "cmd LC_RPATH\n[^\n]*\n *path [^\n]*" _rps "${_lc}")
  set(_rpaths "")
  foreach(_r IN LISTS _rps)
    string(REGEX REPLACE ".*path (.*) \\(offset.*" "\\1" _r "${_r}")
    list(APPEND _rpaths "${_r}")
  endforeach()
  set(_new_rpaths "")
  foreach(_r IN LISTS _rpaths)
    string(REGEX REPLACE "/+$" "" _r_clean "${_r}")
    _in_prefix("${_r_clean}" _r_local)
    if(_r_local)
      _loader_path("${_dir}" "${_r_local}" _new)
      if(_new IN_LIST _rpaths OR _new IN_LIST _new_rpaths)
        list(APPEND _args -delete_rpath "${_r}")
      else()
        list(APPEND _args -rpath "${_r}" "${_new}")
        list(APPEND _new_rpaths "${_new}")
      endif()
    endif()
  endforeach()

  if(NOT _args)
    continue()
  endif()
  if(DRY_RUN)
    message(STATUS "  ${_file_rel}: ${_args}")
    math(EXPR _changed "${_changed} + 1")
    continue()
  endif()
  execute_process(COMMAND "${_install_name_tool}" ${_args} "${_file}"
    RESULT_VARIABLE _res ERROR_VARIABLE _err)
  # install_name_tool warns that the signature is invalidated; only fail on errors
  if(NOT _res EQUAL 0)
    message(FATAL_ERROR "external_relocate_macho: install_name_tool failed for ${_file}: ${_err}")
  endif()
  execute_process(COMMAND "${_codesign}" --force --sign - "${_file}"
    RESULT_VARIABLE _res OUTPUT_QUIET ERROR_VARIABLE _err)
  if(NOT _res EQUAL 0)
    message(FATAL_ERROR "external_relocate_macho: codesign failed for ${_file}: ${_err}")
  endif()
  math(EXPR _changed "${_changed} + 1")
endforeach()

if(DRY_RUN)
  message(STATUS "external_relocate_macho: ${_prefix}: ${_changed} of ${_checked} Mach-O files would be changed (dry run)")
else()
  message(STATUS "external_relocate_macho: ${_prefix}: ${_changed} of ${_checked} Mach-O files made relocatable")
endif()
if(_foreign)
  list(LENGTH _foreign _count)
  list(JOIN _foreign "\n  " _foreign_text)
  set(_text "external_relocate_macho: ${_count} dependencies outside of ${_prefix} and the system (they do not exist on other computers):\n  ${_foreign_text}")
  if(STRICT)
    message(FATAL_ERROR "${_text}")
  else()
    message(WARNING "${_text}")
  endif()
endif()
