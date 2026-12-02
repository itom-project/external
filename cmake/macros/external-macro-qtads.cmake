# - itom software -
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2023, Institut fuer Technische Optik (ITO),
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


#
# Qt Advanced Docking System (ADS): docking system of the itom main window.
#
# LGPL 2.1. It is built as shared library against the Qt of this superbuild and installed
# to qtads-host. itom finds it by its CMake package 'qtadvanceddocking-qt6'
# (target ads::qtadvanceddocking-qt6).
#
# Linux: ADS uses private headers of QtGui (part of qt-host) and links xcb.
#

#
# ADS fetch
#
macro(fetch_qtads)
  ExternalProject_Add(
    qtads-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qtads
    GIT_REPOSITORY ${EXTERNAL_REPO_QTADS}
    GIT_TAG ${EXTERNAL_TAG_QTADS}
    GIT_SHALLOW TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()


#
# ADS compile
#
macro(compile_qtads)
  set(proj qtads-host)
  ExternalProject_Add(
    ${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/qtads
    DOWNLOAD_COMMAND ""
    BUILD_COMMAND ${EXTERNAL_CMAKE_BUILD_COMMAND}
    DEPENDS ${EXTERNAL_DEPENDENCY_QTADS}
    CMAKE_CACHE_ARGS
      # the Qt of this superbuild (qt-host)
      -DCMAKE_PREFIX_PATH:STRING=${CMAKE_PREFIX_PATH}
    CMAKE_ARGS
      ${EXTERNAL_CMAKE_COMMON_ARGS}
      -DCMAKE_INSTALL_PREFIX:PATH=${EXTERNAL_INSTALL_PREFIX}/${proj}
      # fixed library directory (not lib64 or lib/<arch>), see add_to_env below
      -DCMAKE_INSTALL_LIBDIR:STRING=lib
      -DQT_VERSION_MAJOR:STRING=6
      -DBUILD_STATIC:BOOL=OFF
      -DBUILD_EXAMPLES:BOOL=OFF
  )
  add_to_env(${proj}/lib)
  force_build(${proj})
endmacro()
