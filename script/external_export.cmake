# Prepares the installed externals of one platform (3rdParty/<platform>) to be passed to
# other developers, so that they do not have to build the externals themselves:
#
# 1. removes the files that are not needed (script/external_prune_install.cmake);
#    macOS: makes the Mach-O files relocatable (script/external_relocate_macho.cmake);
#    Linux: checks that the ELF files find their dependencies without LD_LIBRARY_PATH and
#    lists the packages of the system they need (script/external_check_elf.cmake)
# 2. packs the whole folder 3rdParty/<platform> into one archive, by default
#    3rdParty/itom-3rdParty-<tag>-<platform>.tar.xz, and writes its SHA256 checksum to
#    <archive>.sha256. <tag> is the latest Git tag of the external repository (git describe
#    --tags --abbrev=0, like version_from_git() for the version of itom shown in the splash
#    screen), e.g. itom-3rdParty-v5.0.0-dev-Win11x64.tar.xz. The paths in the archive start
#    with <platform>/, i.e. extracting the archive in the folder 3rdParty restores
#    3rdParty/<platform>, e.g. with
#      cmake -E tar xf itom-3rdParty-v5.0.0-dev-Win11x64.tar.xz
#    or with tar.exe of Windows.
#
# It is called by the target external_export (EXTERNAL_EXPORT=ON) or directly:
#   cmake -DINSTALL_PREFIX=<itomProject>/3rdParty/<platform> -P external_export.cmake
# Optional:
#   -DARCHIVE=<file>                 archive file (default see above)
#   -DGIT_TAG=<tag>                  tag in the default archive name (default: latest Git
#                                    tag of the external repository)
#   -DPRUNE=OFF                      do not remove files before packing (default ON)
#   -DCHECK_ELF=OFF                  Linux: do not check the ELF files (default ON)
#   -DCOMPRESSION=XZ|Zstd|GZip|None  compression (default XZ: the smallest archive)
#   -DCOMPRESSION_LEVEL=<0..9>       compression level (default 9)
#   -DTHREADS=<n>                    compression threads, 0: all cores (default 0,
#                                    CMake >= 3.30, otherwise single threaded)
#
# GitHub accepts files up to 2 GiB as release assets; a larger archive is reported.

cmake_minimum_required(VERSION 3.18) # file(ARCHIVE_CREATE ... COMPRESSION_LEVEL)

if(_EXTERNAL_EXPORT_PACK)
  # internal second invocation: the working directory is the parent folder of the
  # platform folder, so that the paths in the archive start with <platform>/
  set(_args FORMAT paxr)
  if(NOT COMPRESSION STREQUAL "None")
    list(APPEND _args COMPRESSION ${COMPRESSION} COMPRESSION_LEVEL ${COMPRESSION_LEVEL})
  endif()
  if(CMAKE_VERSION VERSION_GREATER_EQUAL 3.30)
    list(APPEND _args THREADS ${THREADS})
  endif()
  file(ARCHIVE_CREATE OUTPUT "${ARCHIVE}" PATHS "${PLATFORM}" ${_args})
  return()
endif()

if(NOT INSTALL_PREFIX OR NOT IS_DIRECTORY "${INSTALL_PREFIX}")
  message(FATAL_ERROR "external_export: INSTALL_PREFIX ('${INSTALL_PREFIX}') must be the existing folder 3rdParty/<platform>.")
endif()
get_filename_component(INSTALL_PREFIX "${INSTALL_PREFIX}" ABSOLUTE)
get_filename_component(_parent "${INSTALL_PREFIX}" DIRECTORY)
get_filename_component(_platform "${INSTALL_PREFIX}" NAME)

if(NOT DEFINED PRUNE)
  set(PRUNE ON)
endif()
if(NOT COMPRESSION)
  set(COMPRESSION XZ)
endif()
if(NOT DEFINED COMPRESSION_LEVEL)
  set(COMPRESSION_LEVEL 9)
endif()
if(NOT DEFINED THREADS)
  set(THREADS 0)
endif()
set(_extensions XZ ".tar.xz" Zstd ".tar.zst" GZip ".tar.gz" None ".tar")
list(FIND _extensions "${COMPRESSION}" _index)
if(_index LESS 0)
  message(FATAL_ERROR "external_export: COMPRESSION must be XZ, Zstd, GZip or None, got '${COMPRESSION}'.")
endif()
math(EXPR _index "${_index} + 1")
list(GET _extensions ${_index} _extension)
if(NOT ARCHIVE)
  # latest Git tag of the external repository (same as version_from_git() of itom)
  if(NOT GIT_TAG)
    find_package(Git QUIET)
    if(GIT_FOUND)
      execute_process(
        COMMAND "${GIT_EXECUTABLE}" describe --tags --abbrev=0 --first-parent
        WORKING_DIRECTORY "${CMAKE_CURRENT_LIST_DIR}"
        RESULT_VARIABLE _result
        OUTPUT_VARIABLE GIT_TAG
        ERROR_QUIET
        OUTPUT_STRIP_TRAILING_WHITESPACE)
      if(NOT _result EQUAL 0)
        set(GIT_TAG "")
      endif()
    endif()
  endif()
  if(GIT_TAG)
    set(ARCHIVE "${_parent}/itom-3rdParty-${GIT_TAG}-${_platform}${_extension}")
  else()
    message(WARNING "external_export: no Git tag found, the archive name contains no tag.")
    set(ARCHIVE "${_parent}/itom-3rdParty-${_platform}${_extension}")
  endif()
endif()
get_filename_component(ARCHIVE "${ARCHIVE}" ABSOLUTE)

# 1. remove the files that are not needed
if(PRUNE)
  execute_process(
    COMMAND ${CMAKE_COMMAND} -DINSTALL_PREFIX=${INSTALL_PREFIX}
      -P ${CMAKE_CURRENT_LIST_DIR}/external_prune_install.cmake
    RESULT_VARIABLE _result)
  if(NOT _result EQUAL 0)
    message(FATAL_ERROR "external_export: removing the files that are not needed failed.")
  endif()
endif()

# macOS: absolute install names, dependencies and rpaths in the install prefix of this
# computer are made relative (the Mach-O files are changed in place)
if(CMAKE_HOST_APPLE)
  execute_process(
    COMMAND ${CMAKE_COMMAND} -DINSTALL_PREFIX=${INSTALL_PREFIX}
      -P ${CMAKE_CURRENT_LIST_DIR}/external_relocate_macho.cmake
    RESULT_VARIABLE _result)
  if(NOT _result EQUAL 0)
    message(FATAL_ERROR "external_export: making the Mach-O files relocatable failed.")
  endif()
endif()

# Linux: the ELF files are relocatable by the step 'relocate' ($ORIGIN); check that they find
# their dependencies without LD_LIBRARY_PATH and list the packages of the system they need
if(CMAKE_HOST_UNIX AND NOT CMAKE_HOST_APPLE AND NOT CHECK_ELF STREQUAL "OFF")
  execute_process(
    COMMAND ${CMAKE_COMMAND} -DINSTALL_PREFIX=${INSTALL_PREFIX}
      -P ${CMAKE_CURRENT_LIST_DIR}/external_check_elf.cmake
    RESULT_VARIABLE _result)
  if(NOT _result EQUAL 0)
    message(FATAL_ERROR "external_export: checking the ELF files failed.")
  endif()
endif()

# 2. pack the folder
message(STATUS "external_export: packing ${INSTALL_PREFIX} into ${ARCHIVE} (${COMPRESSION}, level ${COMPRESSION_LEVEL}), this takes a while...")
file(REMOVE "${ARCHIVE}" "${ARCHIVE}.sha256")
string(TIMESTAMP _start "%s")
execute_process(
  COMMAND ${CMAKE_COMMAND} -D_EXTERNAL_EXPORT_PACK=ON -DPLATFORM=${_platform}
    -DARCHIVE=${ARCHIVE} -DCOMPRESSION=${COMPRESSION}
    -DCOMPRESSION_LEVEL=${COMPRESSION_LEVEL} -DTHREADS=${THREADS}
    -P ${CMAKE_CURRENT_LIST_FILE}
  WORKING_DIRECTORY "${_parent}"
  RESULT_VARIABLE _result)
if(NOT _result EQUAL 0 OR NOT EXISTS "${ARCHIVE}")
  message(FATAL_ERROR "external_export: creating ${ARCHIVE} failed.")
endif()
string(TIMESTAMP _end "%s")

file(SHA256 "${ARCHIVE}" _hash)
get_filename_component(_archive_name "${ARCHIVE}" NAME)
file(WRITE "${ARCHIVE}.sha256" "${_hash}  ${_archive_name}\n")

file(SIZE "${ARCHIVE}" _size)
math(EXPR _size_mb "${_size} / 1048576")
math(EXPR _minutes "(${_end} - ${_start}) / 60")
message(STATUS "external_export: ${ARCHIVE}: ${_size_mb} MB, ${_minutes} min, SHA256 ${_hash}")
if(_size GREATER 2147483648)
  message(WARNING "external_export: the archive is larger than 2 GiB, the maximum size of a GitHub release asset.")
endif()
