# - itom software
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2026, Institut fuer Technische Optik (ITO),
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

# Superbuild of the external dependencies.
#
# itomProject adds this directory with
#   add_subdirectory(external ${CMAKE_BINARY_DIR}/external/projects)
# so that the generated projects of the external targets (*-fetch, *-host) are not
# placed in the top level build directory. The externals themselves are downloaded and
# built below ${CMAKE_BINARY_DIR}/external (Source, Build, Stamp), independent of this
# binary directory, and installed to EXTERNAL_INSTALL_ROOT (itomProject/3rdParty).

include("${CMAKE_CURRENT_LIST_DIR}/external_setup.cmake")

# Results needed by itomProject after this directory has been processed:
# - EXTERNAL_FLAG_BUILD_COMPLETE: FALSE as long as an external still has to be built
# - CMAKE_PREFIX_PATH: contains the install directories of the externals, used by
#   itom, plugins and designer plugins to find them
# - EXTERNAL_QT_FOUND: Qt (incl. QtWebEngine) is available; then itomProject calls
#   qt_standard_project_setup() in its own scope, as before
set(EXTERNAL_FLAG_BUILD_COMPLETE ${EXTERNAL_FLAG_BUILD_COMPLETE} PARENT_SCOPE)
set(CMAKE_PREFIX_PATH ${CMAKE_PREFIX_PATH} PARENT_SCOPE)
set(EXTERNAL_QT_FOUND ${Qt6_FOUND} PARENT_SCOPE)

# itomProject includes external_use_installed.cmake in its own scope afterwards: it
# restricts the search of itom, plugins and designer plugins to the installed
# externals and sets Python_ROOT_DIR, Qt_Prefix_DIR, ... (also without this superbuild).
