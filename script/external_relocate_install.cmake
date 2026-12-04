# Makes the installation of an external project relocatable, so that the directory
# EXTERNAL_INSTALL_ROOT (itomProject/3rdParty) can be moved, or its content be
# downloaded instead of built:
#
# 1. RUNPATH / RPATH of the installed ELF files (Linux): every entry that points into
#    the install prefix of this platform (3rdParty/<platform>) is replaced by a path
#    relative to $ORIGIN, e.g.
#      /home/me/itomProject/3rdParty/Ubuntu2604/boost-1.91.0/lib
#    in 3rdParty/Ubuntu2604/pcl-1.15.1/lib/libpcl_io.so becomes
#      $ORIGIN/../../boost-1.91.0/lib
#    Some projects (e.g. OpenCV, PCL) hard-code an absolute CMAKE_INSTALL_RPATH and
#    CMAKE_INSTALL_RPATH_USE_LINK_PATH. Other entries (e.g. system directories,
#    $ORIGIN) are kept.
# 2. pkg-config files (*.pc, e.g. of FFmpeg and GStreamer, used by the OpenCV build):
#    the install prefix is replaced by a path relative to ${pcfiledir}, e.g.
#      prefix=/home/me/itomProject/3rdParty/Ubuntu2604/ffmpeg-5.1.4
#    in ffmpeg-5.1.4/lib/pkgconfig/libavcodec.pc becomes
#      prefix=${pcfiledir}/../../../ffmpeg-5.1.4
#
# Usage: cmake -DINSTALL_DIR=<install dir of the project>
#              -DINSTALL_PREFIX=<common install prefix of all externals> -P <this file>

cmake_minimum_required(VERSION 3.21) # file(RPATH_SET)

if(NOT INSTALL_DIR OR NOT INSTALL_PREFIX)
  message(FATAL_ERROR "external_relocate_install: INSTALL_DIR ('${INSTALL_DIR}') and INSTALL_PREFIX ('${INSTALL_PREFIX}') are required.")
endif()
if(NOT IS_DIRECTORY "${INSTALL_DIR}")
  message(STATUS "external_relocate_install: ${INSTALL_DIR} does not exist, skipped.")
  return()
endif()
string(REGEX REPLACE "/+$" "" _prefix "${INSTALL_PREFIX}")

file(GLOB_RECURSE _files LIST_DIRECTORIES false "${INSTALL_DIR}/*")
set(_changed_elf 0)
set(_changed_pc 0)
foreach(_file IN LISTS _files)
  if(IS_SYMLINK "${_file}")
    continue()
  endif()
  get_filename_component(_file_dir "${_file}" DIRECTORY)

  # 2. pkg-config files
  if(_file MATCHES "\\.pc$")
    file(READ "${_file}" _content)
    string(FIND "${_content}" "${_prefix}/" _pos)
    if(NOT _pos EQUAL -1)
      file(RELATIVE_PATH _rel "${_file_dir}" "${_prefix}")
      string(REGEX REPLACE "/+$" "" _rel "${_rel}")
      string(REPLACE "${_prefix}/" "\${pcfiledir}/${_rel}/" _content "${_content}")
      file(WRITE "${_file}" "${_content}")
      math(EXPR _changed_pc "${_changed_pc} + 1")
    endif()
    continue()
  endif()

  # 1. only regular ELF files (shared libraries, executables); symlinks point to them
  file(READ "${_file}" _magic LIMIT 4 HEX)
  if(NOT _magic STREQUAL "7f454c46")
    continue()
  endif()

  # READ_ELF does not set a variable if the entry does not exist
  unset(_runpath)
  unset(_rpath)
  file(READ_ELF "${_file}" RUNPATH _runpath RPATH _rpath)
  # READ_ELF returns the entries as CMake list; the ELF string separates them by ':'
  if(_runpath)
    set(_old "${_runpath}")
  elseif(_rpath)
    set(_old "${_rpath}")
  else()
    continue()
  endif()
  string(REPLACE ";" ":" _old "${_old}")

  string(REPLACE ":" ";" _entries "${_old}")
  set(_new_entries "")
  foreach(_entry IN LISTS _entries)
    string(REGEX REPLACE "/+$" "" _entry_clean "${_entry}")
    string(FIND "${_entry_clean}/" "${_prefix}/" _pos)
    if(_pos EQUAL 0)
      file(RELATIVE_PATH _rel "${_file_dir}" "${_entry_clean}")
      if(_rel STREQUAL "")
        set(_entry "$ORIGIN")
      else()
        set(_entry "$ORIGIN/${_rel}")
      endif()
    endif()
    list(APPEND _new_entries "${_entry}")
  endforeach()
  list(REMOVE_DUPLICATES _new_entries)
  list(JOIN _new_entries ":" _new)

  if(_new STREQUAL _old)
    continue()
  endif()
  # the ELF string table entry can only be shortened, not extended
  string(LENGTH "${_old}" _old_len)
  string(LENGTH "${_new}" _new_len)
  if(_new_len GREATER _old_len)
    message(WARNING "external_relocate_install: new RUNPATH of ${_file} is longer than the old one; kept '${_old}'.")
    continue()
  endif()
  file(RPATH_SET FILE "${_file}" NEW_RPATH "${_new}")
  math(EXPR _changed_elf "${_changed_elf} + 1")
endforeach()

message(STATUS "external_relocate_install: ${INSTALL_DIR}: ${_changed_elf} RUNPATH(s), ${_changed_pc} pkg-config file(s) made relocatable.")
