# Removes files from the installation of an external project, that are neither needed for
# the CMake configuration of itomProject nor for the build of itom, its plugins and
# designer plugins, nor at runtime (EXTERNAL_EXPORT=ON or EXTERNAL_CLEAN_BUILD=4). This
# reduces the size of the installation (3rdParty/<platform>), e.g. before it is passed to other
# developers.
#
# Removed (each only if present):
# 1. all projects: the folders doc, docs, share/doc, sbom, examples and samples (directly in
#    the install directory of the project), all __pycache__ folders (Python creates them
#    again when a module is imported) and SBOM files (*.spdx, *.spdx.json)
# 2. Python: Lib/test (test suite of Python itself; Doc is removed by 1.)
# 3. Qt: the static libraries of the QML tooling (QML language server, linter, formatter,
#    qmltc), which are only used by the Qt tools qmlls, qmllint, qmlformat and qmltc
#    themselves (about 1.5 GB), together with their private CMake packages. No other Qt
#    package depends on them. The executables stay, since Qt6CoreTools and Qt6ToolsTools
#    import most of the tools, and CMake fails if an imported file is missing. Only
#    webenginedriver.exe (WebDriver for automated tests of web pages) is removed.
#
# Usage:
#   cmake -DINSTALL_DIR=<install dir of one project> -P <this file>
#   cmake -DINSTALL_PREFIX=<3rdParty/<platform>> -P <this file>    (all projects in it)
# Optional:
#   -DDRY_RUN=ON              only list what would be removed (and its size)
#   -DBACKUP_DIR=<directory>  move the files there (same relative path) instead of deleting
#                             them, e.g. to test an itom build without them

cmake_minimum_required(VERSION 3.14) # file(SIZE)

if(INSTALL_DIR)
  set(_install_dirs "${INSTALL_DIR}")
elseif(INSTALL_PREFIX)
  file(GLOB _install_dirs LIST_DIRECTORIES true "${INSTALL_PREFIX}/*")
  list(FILTER _install_dirs EXCLUDE REGEX "/\\.[^/]*$")
else()
  message(FATAL_ERROR "external_prune_install: INSTALL_DIR or INSTALL_PREFIX is required.")
endif()

# returns the size of a file or a folder (with all its files) in bytes
function(_prune_size path out_var)
  set(_size 0)
  if(IS_DIRECTORY "${path}")
    file(GLOB_RECURSE _files LIST_DIRECTORIES false "${path}/*")
  else()
    set(_files "${path}")
  endif()
  foreach(_file IN LISTS _files)
    if(NOT IS_SYMLINK "${_file}")
      file(SIZE "${_file}" _file_size)
      math(EXPR _size "${_size} + ${_file_size}")
    endif()
  endforeach()
  set(${out_var} ${_size} PARENT_SCOPE)
endfunction()

set(_total_size 0)
set(_total_count 0)

foreach(_dir IN LISTS _install_dirs)
  if(NOT IS_DIRECTORY "${_dir}")
    message(STATUS "external_prune_install: ${_dir} does not exist, skipped.")
    continue()
  endif()
  get_filename_component(_dir "${_dir}" ABSOLUTE)
  get_filename_component(_project "${_dir}" NAME)
  set(_paths "")

  # 1. all projects (the folder names are compared case-insensitively, e.g. Doc of Python;
  # the paths keep their real spelling, see the comparison of the paths below)
  file(GLOB _children LIST_DIRECTORIES true "${_dir}/*" "${_dir}/share/*")
  foreach(_child IN LISTS _children)
    file(RELATIVE_PATH _rel "${_dir}" "${_child}")
    string(TOLOWER "${_rel}" _rel)
    if(IS_DIRECTORY "${_child}" AND _rel MATCHES "^(doc|docs|share/doc|sbom|examples|samples)$")
      list(APPEND _paths "${_child}")
    endif()
  endforeach()
  file(GLOB_RECURSE _entries LIST_DIRECTORIES true "${_dir}/*")
  foreach(_entry IN LISTS _entries)
    if(_entry MATCHES "/__pycache__$" AND IS_DIRECTORY "${_entry}")
      list(APPEND _paths "${_entry}")
    elseif(_entry MATCHES "\\.spdx(\\.json)?$" AND NOT IS_DIRECTORY "${_entry}")
      list(APPEND _paths "${_entry}")
    endif()
  endforeach()

  # 2. Python
  if(EXISTS "${_dir}/Lib/os.py" AND IS_DIRECTORY "${_dir}/Lib/test")
    list(APPEND _paths "${_dir}/Lib/test")
  endif()
  # Linux/macOS: lib/python3.x/test
  file(GLOB _python_libs LIST_DIRECTORIES true "${_dir}/lib/python3.*")
  foreach(_python_lib IN LISTS _python_libs)
    if(EXISTS "${_python_lib}/os.py" AND IS_DIRECTORY "${_python_lib}/test")
      list(APPEND _paths "${_python_lib}/test")
    endif()
  endforeach()

  # 3. Qt
  if(IS_DIRECTORY "${_dir}/lib/cmake/Qt6")
    foreach(_module QmlDom QmlLS QmlLint QmlFormat Qmltc)
      foreach(_suffix "" d)
        foreach(_ext lib prl)
          if(EXISTS "${_dir}/lib/Qt6${_module}${_suffix}.${_ext}")
            list(APPEND _paths "${_dir}/lib/Qt6${_module}${_suffix}.${_ext}")
          endif()
        endforeach()
        # Linux/macOS: lib/libQt6<module>.a and .prl
        foreach(_ext a prl)
          if(EXISTS "${_dir}/lib/libQt6${_module}${_suffix}.${_ext}")
            list(APPEND _paths "${_dir}/lib/libQt6${_module}${_suffix}.${_ext}")
          endif()
        endforeach()
      endforeach()
      if(IS_DIRECTORY "${_dir}/lib/cmake/Qt6${_module}Private")
        list(APPEND _paths "${_dir}/lib/cmake/Qt6${_module}Private")
      endif()
    endforeach()
    if(EXISTS "${_dir}/bin/webenginedriver.exe")
      list(APPEND _paths "${_dir}/bin/webenginedriver.exe")
    endif()
  endif()

  # __pycache__ folders inside an already listed folder (e.g. Lib/test) are removed with it.
  # Windows: paths are compared case-insensitively.
  list(REMOVE_DUPLICATES _paths)
  set(_selected "")
  foreach(_path IN LISTS _paths)
    set(_inside FALSE)
    set(_path_cmp "${_path}")
    if(CMAKE_HOST_WIN32)
      string(TOLOWER "${_path_cmp}" _path_cmp)
    endif()
    foreach(_other IN LISTS _paths)
      if(CMAKE_HOST_WIN32)
        string(TOLOWER "${_other}" _other)
      endif()
      string(FIND "${_path_cmp}" "${_other}/" _pos)
      if(_pos EQUAL 0)
        set(_inside TRUE)
        break()
      endif()
    endforeach()
    if(NOT _inside)
      list(APPEND _selected "${_path}")
    endif()
  endforeach()

  set(_project_size 0)
  foreach(_path IN LISTS _selected)
    if(NOT EXISTS "${_path}" AND NOT IS_SYMLINK "${_path}")
      continue()
    endif()
    _prune_size("${_path}" _size)
    math(EXPR _project_size "${_project_size} + ${_size}")
    file(RELATIVE_PATH _rel "${_dir}" "${_path}")
    if(DRY_RUN)
      math(EXPR _size_kb "${_size} / 1024")
      message(STATUS "  would remove ${_project}/${_rel} (${_size_kb} KB)")
    elseif(BACKUP_DIR)
      get_filename_component(_target "${BACKUP_DIR}/${_project}/${_rel}" ABSOLUTE)
      get_filename_component(_target_parent "${_target}" DIRECTORY)
      file(MAKE_DIRECTORY "${_target_parent}")
      file(RENAME "${_path}" "${_target}")
    else()
      file(REMOVE_RECURSE "${_path}")
    endif()
  endforeach()

  list(LENGTH _selected _count)
  if(_count GREATER 0)
    math(EXPR _project_mb "${_project_size} / 1048576")
    message(STATUS "external_prune_install: ${_project}: ${_count} files/folders, ${_project_mb} MB")
  endif()
  math(EXPR _total_size "${_total_size} + ${_project_size}")
  math(EXPR _total_count "${_total_count} + ${_count}")
endforeach()

math(EXPR _total_mb "${_total_size} / 1048576")
if(DRY_RUN)
  message(STATUS "external_prune_install: would remove ${_total_count} files/folders, ${_total_mb} MB (dry run)")
elseif(BACKUP_DIR)
  message(STATUS "external_prune_install: moved ${_total_count} files/folders, ${_total_mb} MB, to ${BACKUP_DIR}")
else()
  message(STATUS "external_prune_install: removed ${_total_count} files/folders, ${_total_mb} MB")
endif()
