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

# Download of the prebuilt externals (EXTERNAL_DOWNLOAD_PREBUILT, default ON)
#
# Before the externals are checked (and built if missing), the prebuilt externals of
# this platform are downloaded instead, if they are available:
#   ${EXTERNAL_PREBUILT_URL}/<tag>/itom-3rdParty-<tag>-<platform>.tar.xz (+ .sha256)
# i.e. the archive created by the target external_export (EXTERNAL_EXPORT, see
# script/external_export.cmake) and published as asset of the GitHub release <tag> of
# the external repository. <tag> is EXTERNAL_PREBUILT_TAG or, if empty, the latest Git
# tag of the external repository (git describe --tags --abbrev=0, like the name of the
# archive in external_export.cmake).
#
# The download is only done if the folder ${EXTERNAL_INSTALL_PREFIX}
# (3rdParty/<platform>) does not exist or is empty, i.e. installed externals are never
# overwritten. Delete or rename the folder to download the externals again. If no
# archive is available (e.g. for another platform or tag), or the download fails, the
# externals are built as before.
#
# Steps:
# 1. download <archive>.sha256; if it does not exist, nothing is downloaded,
# 2. download the archive to <build>/external/Download/itom-3rdParty and check its
#    SHA256 (an existing download with the right checksum is used again),
# 3. extract it to ${EXTERNAL_INSTALL_ROOT}/.itom-3rdParty-extract,
# 4. replace the install prefix of the machine that created the archive (absolute
#    paths in *.cmake and *.pc files, e.g. in FFTW3Config.cmake, flann-targets.cmake
#    and PCLConfig.cmake; Linux/macOS: also in scripts and in the configuration of
#    Python) by ${EXTERNAL_INSTALL_PREFIX},
# 5. move the folder <platform> to ${EXTERNAL_INSTALL_PREFIX}.
# With EXTERNAL_CLEAN_BUILD >= 3 the downloaded archive is deleted afterwards.
#
# The following checks of external_setup.cmake then find the downloaded externals and
# only build the externals that are missing in the archive or have another version
# (the install directories contain the version, see external_install_dirs.cmake).

option(EXTERNAL_DOWNLOAD_PREBUILT
  "Download the prebuilt externals of this platform (archive itom-3rdParty-<tag>-<platform>.tar.xz of the release <tag>) instead of building them, if available and 3rdParty/<platform> does not exist yet." ON)
set(EXTERNAL_PREBUILT_URL "https://github.com/itom-project/external/releases/download"
  CACHE STRING "Base URL of the prebuilt externals: <url>/<tag>/itom-3rdParty-<tag>-<platform>.tar.xz")
set(EXTERNAL_PREBUILT_TAG "" CACHE STRING
  "Tag of the prebuilt externals to download; empty: latest Git tag of the external repository.")

# directory of this file (external/cmake), for git describe
set(_EXTERNAL_DOWNLOAD_LIST_DIR "${CMAKE_CURRENT_LIST_DIR}")

# Replaces the absolute install prefix of the machine that created the archive in the
# *.cmake and *.pc files (Linux/macOS: and in some text files, see below) below <dir>
# (the extracted folder <platform>) by <new_prefix>.
function(_external_relocate_prebuilt dir platform new_prefix)
  file(GLOB_RECURSE _files LIST_DIRECTORIES false "${dir}/*.cmake" "${dir}/*.pc")
  if(NOT CMAKE_HOST_WIN32)
    # Linux/macOS: also text files with the install prefix of the Python installation and
    # of other autotools projects: scripts in bin (shebang lines of pip, python3-config,
    # ...), _sysconfigdata*.py, the Makefile of the Python configuration and libtool
    # files. Binaries (Mach-O, ELF) are skipped; macOS: the Mach-O files of the archive
    # are already relocatable (script/external_relocate_macho.cmake).
    file(GLOB_RECURSE _text_files LIST_DIRECTORIES false
      "${dir}/*/bin/*" "${dir}/*/lib/python*/_sysconfigdata*.py"
      "${dir}/*/lib/python*/config-*/Makefile" "${dir}/*/lib/*.la" "${dir}/*/lib/*.sh")
    foreach(_file IN LISTS _text_files)
      if(IS_SYMLINK "${_file}")
        continue()
      endif()
      file(READ "${_file}" _magic LIMIT 4 HEX)
      if(_magic MATCHES "^(cffaedfe|cefaedfe|cafebabe|cafebabf|7f454c46)$")
        continue()
      endif()
      list(APPEND _files "${_file}")
    endforeach()
  endif()
  # absolute paths ending with /<platform>/, after a quote, blank, "(", "=" or "!" (shebang
  # line; a blank is put before each line; Windows: with drive letter)
  if(CMAKE_HOST_WIN32)
    set(_path_regex "[A-Za-z]:/[^\"';<>|\t ]*/${platform}/")
  else()
    set(_path_regex "/[^\"';<>|\t ]*/${platform}/")
  endif()
  set(_old_prefixes "")
  set(_candidates "")
  foreach(_file IN LISTS _files)
    file(STRINGS "${_file}" _lines REGEX "/${platform}/")
    if(NOT _lines)
      continue()
    endif()
    list(APPEND _candidates "${_file}")
    foreach(_line IN LISTS _lines)
      string(REGEX MATCHALL "[\"'( \t=!]${_path_regex}" _matches " ${_line}")
      foreach(_match IN LISTS _matches)
        string(REGEX REPLACE "^[\"'( \t=!]" "" _match "${_match}")
        string(REGEX REPLACE "/$" "" _match "${_match}")
        if(NOT _match STREQUAL "${new_prefix}")
          list(APPEND _old_prefixes "${_match}")
        endif()
      endforeach()
    endforeach()
  endforeach()
  list(REMOVE_DUPLICATES _old_prefixes)
  if(NOT _old_prefixes)
    message(STATUS "Prebuilt externals: no absolute paths to replace")
    return()
  endif()

  set(_changed 0)
  foreach(_file IN LISTS _candidates)
    file(READ "${_file}" _content)
    set(_new_content "${_content}")
    foreach(_old IN LISTS _old_prefixes)
      string(REPLACE "${_old}/" "${new_prefix}/" _new_content "${_new_content}")
    endforeach()
    if(NOT _new_content STREQUAL _content)
      file(WRITE "${_file}" "${_new_content}")
      math(EXPR _changed "${_changed} + 1")
    endif()
  endforeach()
  message(STATUS "Prebuilt externals: install prefix '${_old_prefixes}' replaced in ${_changed} files")
endfunction()

function(_external_download_prebuilt)
  # only once per configuration (this file is included more than once)
  get_property(_done GLOBAL PROPERTY EXTERNAL_DOWNLOAD_PREBUILT_DONE)
  if(_done)
    return()
  endif()
  set_property(GLOBAL PROPERTY EXTERNAL_DOWNLOAD_PREBUILT_DONE TRUE)

  if(NOT EXTERNAL_DOWNLOAD_PREBUILT OR EXTERNAL_FORCE_BUILD)
    return()
  endif()
  # never overwrite installed externals
  if(IS_DIRECTORY "${EXTERNAL_INSTALL_PREFIX}")
    file(GLOB _content "${EXTERNAL_INSTALL_PREFIX}/*")
    if(_content)
      return()
    endif()
  endif()

  set(_tag "${EXTERNAL_PREBUILT_TAG}")
  if(NOT _tag)
    find_package(Git QUIET)
    if(GIT_FOUND)
      execute_process(
        COMMAND "${GIT_EXECUTABLE}" describe --tags --abbrev=0 --first-parent
        WORKING_DIRECTORY "${_EXTERNAL_DOWNLOAD_LIST_DIR}"
        RESULT_VARIABLE _result
        OUTPUT_VARIABLE _tag
        ERROR_QUIET
        OUTPUT_STRIP_TRAILING_WHITESPACE)
      if(NOT _result EQUAL 0)
        set(_tag "")
      endif()
    endif()
  endif()
  if(NOT _tag)
    message(STATUS "Prebuilt externals: no Git tag of the external repository found, the externals are built (set EXTERNAL_PREBUILT_TAG to download them).")
    return()
  endif()

  set(_name "itom-3rdParty-${_tag}-${EXTERNAL_PLATFORM_NAME}.tar.xz")
  set(_url "${EXTERNAL_PREBUILT_URL}/${_tag}/${_name}")
  set(_download_dir "${CMAKE_BINARY_DIR}/external/Download/itom-3rdParty")
  set(_archive "${_download_dir}/${_name}")

  # 1. checksum (shows whether the archive exists)
  file(DOWNLOAD "${_url}.sha256" "${_archive}.sha256" STATUS _status TIMEOUT 60)
  list(GET _status 0 _code)
  if(NOT _code EQUAL 0)
    list(GET _status 1 _message)
    message(STATUS "Prebuilt externals: ${_url} is not available (${_message}), the externals are built.")
    file(REMOVE "${_archive}.sha256")
    return()
  endif()
  file(READ "${_archive}.sha256" _expected)
  if(NOT _expected MATCHES "^([0-9a-fA-F]+)[ \t]")
    message(WARNING "Prebuilt externals: ${_url}.sha256 contains no SHA256 checksum, the externals are built.")
    return()
  endif()
  string(TOLOWER "${CMAKE_MATCH_1}" _expected)

  # 2. archive
  if(EXISTS "${_archive}")
    file(SHA256 "${_archive}" _hash)
    if(NOT _hash STREQUAL _expected)
      file(REMOVE "${_archive}")
    endif()
  endif()
  if(NOT EXISTS "${_archive}")
    message(STATUS "Prebuilt externals: downloading ${_url}, this takes a while...")
    string(TIMESTAMP _start "%s")
    file(DOWNLOAD "${_url}" "${_archive}.part" STATUS _status SHOW_PROGRESS INACTIVITY_TIMEOUT 120)
    list(GET _status 0 _code)
    if(NOT _code EQUAL 0)
      list(GET _status 1 _message)
      message(WARNING "Prebuilt externals: downloading ${_url} failed (${_message}), the externals are built.")
      file(REMOVE "${_archive}.part")
      return()
    endif()
    file(SHA256 "${_archive}.part" _hash)
    if(NOT _hash STREQUAL _expected)
      message(WARNING "Prebuilt externals: wrong SHA256 checksum of ${_url} (${_hash}, expected ${_expected}), the externals are built.")
      file(REMOVE "${_archive}.part")
      return()
    endif()
    file(RENAME "${_archive}.part" "${_archive}")
    string(TIMESTAMP _end "%s")
    file(SIZE "${_archive}" _size)
    math(EXPR _size "${_size} / 1048576")
    math(EXPR _seconds "${_end} - ${_start}")
    message(STATUS "Prebuilt externals: downloaded ${_size} MB in ${_seconds} s")
  endif()

  # 3. extract (the paths in the archive start with <platform>/)
  set(_extract_dir "${EXTERNAL_INSTALL_ROOT}/.itom-3rdParty-extract")
  message(STATUS "Prebuilt externals: extracting ${_name} to ${EXTERNAL_INSTALL_PREFIX}, this takes a while...")
  file(REMOVE_RECURSE "${_extract_dir}")
  file(MAKE_DIRECTORY "${_extract_dir}")
  execute_process(
    COMMAND ${CMAKE_COMMAND} -E tar xf "${_archive}"
    WORKING_DIRECTORY "${_extract_dir}"
    RESULT_VARIABLE _result)
  if(NOT _result EQUAL 0)
    message(FATAL_ERROR "Prebuilt externals: extracting ${_archive} failed (disk full?). Delete ${_extract_dir} and the archive, then configure again.")
  endif()
  if(NOT IS_DIRECTORY "${_extract_dir}/${EXTERNAL_PLATFORM_NAME}")
    message(WARNING "Prebuilt externals: ${_name} contains no folder ${EXTERNAL_PLATFORM_NAME}, the externals are built.")
    file(REMOVE_RECURSE "${_extract_dir}")
    return()
  endif()

  # 4. absolute paths of the machine that created the archive
  _external_relocate_prebuilt("${_extract_dir}/${EXTERNAL_PLATFORM_NAME}"
    "${EXTERNAL_PLATFORM_NAME}" "${EXTERNAL_INSTALL_PREFIX}")

  # 5. move to 3rdParty/<platform> (an empty folder is replaced)
  if(IS_DIRECTORY "${EXTERNAL_INSTALL_PREFIX}")
    file(REMOVE_RECURSE "${EXTERNAL_INSTALL_PREFIX}")
  endif()
  file(RENAME "${_extract_dir}/${EXTERNAL_PLATFORM_NAME}" "${EXTERNAL_INSTALL_PREFIX}")
  file(REMOVE_RECURSE "${_extract_dir}")
  if(EXTERNAL_CLEAN_BUILD GREATER_EQUAL 3)
    file(REMOVE "${_archive}" "${_archive}.sha256")
  endif()
  message(STATUS "Prebuilt externals: ${_tag} installed in ${EXTERNAL_INSTALL_PREFIX}")
endfunction()

_external_download_prebuilt()
