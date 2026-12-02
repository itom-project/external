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
# along with multipoint. If not, see <http://www.gnu.org/licenses/>.

# Resources and Instructions: https://www.tcpdump.org/

#
# python fetch
#
macro(fetch_python)
  ExternalProject_Add(
    python-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/python
    GIT_REPOSITORY ${EXTERNAL_REPO_PYTHON}
    GIT_TAG v${EXTERNAL_VERSION_PYTHON}
    GIT_SHALLOW TRUE
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()


#
# python compile
#
macro(compile_python)

  # Python Cofigure Command
  set( Python_Configure_Command )
  set( Python_Build_Command )
  set( Python_Install_Command )
  if( UNIX )
    # CPython is an autotools project: configure + make (out-of-tree in BINARY_DIR)
    set( Python_Configure_Command ${EXTERNAL_SOURCE_PREFIX}/python/configure --prefix=${EXTERNAL_INSTALL_PREFIX}/python-host --enable-optimizations)
    set( Python_Build_Command ${EXTERNAL_MAKE_EXECUTABLE} -j${EXTERNAL_PARALLEL_JOBS})
    set( Python_Install_Command ${EXTERNAL_MAKE_EXECUTABLE} install )
  else()
    if( WIN32 )
      # Run build.bat inside the Visual Studio developer environment (see
      # external_vsdevenv_wrapper()). CPython's PCbuild/python.props only maps
      # Visual Studio versions it knows to a platform toolset and otherwise
      # falls back to v140 (VS 2015) - e.g. CPython 3.13 with VS 2026. Therefore
      # pass the toolset of the compiler used for this build explicitly, as
      # environment variable (MSBuild reads environment variables as properties;
      # "/p:PlatformToolset=..." would be split at "=" by the batch files).
      external_vsdevenv_wrapper(PYTHON_RUN)
      set( Python_Configure_Command ${CMAKE_COMMAND} -E env)
      if( MSVC_TOOLSET_VERSION )
        list( APPEND Python_Configure_Command PlatformToolset=v${MSVC_TOOLSET_VERSION} )
      endif()
      list( APPEND Python_Configure_Command ${PYTHON_RUN} ${EXTERNAL_SOURCE_PREFIX}/python/PCbuild/build.bat)
      set( Python_Build_Command ${CMAKE_COMMAND} -E echo "Skipping build step." )
      set( Python_Install_Command ${CMAKE_COMMAND} -E echo "Skipping install step." )
    endif()
  endif()

  
  set(proj python-host)
  ExternalProject_Add(
    ${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/python
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/python-host
    DOWNLOAD_COMMAND ""
    DEPENDS python-fetch
    CONFIGURE_COMMAND ${Python_Configure_Command}
    BUILD_COMMAND ${Python_Build_Command}
    INSTALL_COMMAND ${Python_Install_Command}
  )
  add_to_env(${proj}/lib)
  force_build(${proj})
endmacro()