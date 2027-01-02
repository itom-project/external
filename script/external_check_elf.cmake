# Linux: checks that the ELF files (shared libraries, Python extension modules, programs)
# of the installed externals 3rdParty/<platform> find their dependencies without
# LD_LIBRARY_PATH, i.e. only with their RUNPATH ($ORIGIN, see
# script/external_relocate_install.cmake) and the directories of the system. This is
# required if the folder is moved or downloaded (EXTERNAL_EXPORT, EXTERNAL_DOWNLOAD_PREBUILT).
#
# Reported:
# - the dependencies that are not found, with the files that need them (warning),
# - the libraries of the system that are needed and, if dpkg-query exists, their
#   packages: they must be installed on the computers that download the externals.
#
# It is called by script/external_export.cmake on Linux or directly:
#   cmake -DINSTALL_PREFIX=<itomProject>/3rdParty/<platform> -P external_check_elf.cmake
# Optional:
#   -DFATAL=ON   stop with an error if a dependency is not found (default: warning)

cmake_minimum_required(VERSION 3.16) # file(GET_RUNTIME_DEPENDENCIES) in script mode

if(NOT INSTALL_PREFIX OR NOT IS_DIRECTORY "${INSTALL_PREFIX}")
  message(FATAL_ERROR "external_check_elf: INSTALL_PREFIX ('${INSTALL_PREFIX}') must be the existing folder 3rdParty/<platform>.")
endif()
get_filename_component(INSTALL_PREFIX "${INSTALL_PREFIX}" ABSOLUTE)

# only the RUNPATH of the files and the directories of the system
unset(ENV{LD_LIBRARY_PATH})
set(CMAKE_GET_RUNTIME_DEPENDENCIES_PLATFORM "linux+elf")

# regular ELF files; symlinks (e.g. libfoo.so -> libfoo.so.1.2) point to them
file(GLOB_RECURSE _files LIST_DIRECTORIES false "${INSTALL_PREFIX}/*")
set(_libraries "")
set(_executables "")
foreach(_file IN LISTS _files)
  if(IS_SYMLINK "${_file}")
    continue()
  endif()
  file(READ "${_file}" _magic LIMIT 4 HEX)
  if(NOT _magic STREQUAL "7f454c46")
    continue()
  endif()
  if(_file MATCHES "\\.so(\\.[0-9.]+)?$")
    list(APPEND _libraries "${_file}")
  else()
    list(APPEND _executables "${_file}")
  endif()
endforeach()
list(LENGTH _libraries _num_libraries)
list(LENGTH _executables _num_executables)
message(STATUS "external_check_elf: checking ${_num_libraries} libraries and ${_num_executables} programs in ${INSTALL_PREFIX}")

file(GET_RUNTIME_DEPENDENCIES
  LIBRARIES ${_libraries}
  EXECUTABLES ${_executables}
  RESOLVED_DEPENDENCIES_VAR _resolved
  UNRESOLVED_DEPENDENCIES_VAR _unresolved
  CONFLICTING_DEPENDENCIES_PREFIX _conflicting)
# the same file name at different places (e.g. libraries bundled in several wheels, such as
# pillow.libs and opencv_python.libs): found as well
foreach(_name IN LISTS _conflicting_FILENAMES)
  list(APPEND _resolved ${_conflicting_${_name}})
endforeach()

# dependencies outside of the installation: libraries of the system
set(_system "")
foreach(_dep IN LISTS _resolved)
  string(FIND "${_dep}" "${INSTALL_PREFIX}/" _pos)
  if(NOT _pos EQUAL 0)
    list(APPEND _system "${_dep}")
  endif()
endforeach()
list(SORT _system)
list(LENGTH _system _num_system)
set(_packages "")
find_program(_dpkg_query dpkg-query)
if(_dpkg_query AND _system)
  foreach(_dep IN LISTS _system)
    # the package owns the real file, e.g. /usr/lib/x86_64-linux-gnu/libz.so.1.3
    get_filename_component(_real "${_dep}" REALPATH)
    execute_process(COMMAND ${_dpkg_query} -S "${_real}"
      OUTPUT_VARIABLE _out ERROR_QUIET RESULT_VARIABLE _result)
    if(_result EQUAL 0 AND _out MATCHES "^([^:,]+)")
      list(APPEND _packages "${CMAKE_MATCH_1}")
    endif()
  endforeach()
  list(REMOVE_DUPLICATES _packages)
  list(SORT _packages)
endif()
message(STATUS "external_check_elf: ${_num_system} libraries of the system are needed")

# libraries of the system with the same name as a library of the installation (e.g.
# libgstreamer-1.0.so.0 of the GStreamer of the system instead of the external one): the
# file that needs it lacks the RUNPATH into the installation
set(_installed_names "")
foreach(_file IN LISTS _files)
  if(_file MATCHES "/(lib[^/]*\\.so[^/]*)$")
    list(APPEND _installed_names "${CMAKE_MATCH_1}")
  endif()
endforeach()
set(_shadowed "")
foreach(_dep IN LISTS _system)
  get_filename_component(_name "${_dep}" NAME)
  if(_name IN_LIST _installed_names)
    list(APPEND _shadowed "${_dep}")
  endif()
endforeach()
if(_shadowed)
  list(JOIN _shadowed "\n  " _shadowed_str)
  message(WARNING "external_check_elf: libraries of the system are used instead of the same libraries of the installation (RUNPATH missing):\n  ${_shadowed_str}")
endif()
if(_packages)
  list(JOIN _packages " " _packages_str)
  message(STATUS "external_check_elf: packages of these libraries: ${_packages_str}")
endif()

if(NOT _unresolved)
  message(STATUS "external_check_elf: all dependencies are found without LD_LIBRARY_PATH")
  return()
endif()

# name the files that need the missing libraries (checked one by one, only if needed)
set(_report "")
foreach(_file IN LISTS _libraries _executables)
  if(_file IN_LIST _executables)
    set(_kind EXECUTABLES)
  else()
    set(_kind LIBRARIES)
  endif()
  file(GET_RUNTIME_DEPENDENCIES ${_kind} "${_file}"
    UNRESOLVED_DEPENDENCIES_VAR _file_unresolved
    CONFLICTING_DEPENDENCIES_PREFIX _file_conflicting)
  if(_file_unresolved)
    file(RELATIVE_PATH _rel "${INSTALL_PREFIX}" "${_file}")
    list(JOIN _file_unresolved ", " _names)
    string(APPEND _report "\n  ${_rel}: ${_names}")
  endif()
endforeach()
list(JOIN _unresolved ", " _unresolved_str)
set(_msg "external_check_elf: dependencies that are not found without LD_LIBRARY_PATH: ${_unresolved_str}${_report}")
if(FATAL)
  message(FATAL_ERROR "${_msg}")
else()
  message(WARNING "${_msg}")
endif()
