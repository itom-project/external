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

# Install directories of the external projects.
#
# Every external is installed to ${EXTERNAL_INSTALL_PREFIX}/<name>-<version>
# (EXTERNAL_INSTALL_PREFIX = itomProject/3rdParty/<platform> by default), like
# versioned installations on Linux (e.g. /opt/qt-6.12.0), for example
#   3rdParty/Ubuntu2604/qt-6.12.0, 3rdParty/Win11x64/opencv-5.1.0
# QtWebEngine is installed into the Qt directory.
#
# For every external <KEY> this file defines
#   EXTERNAL_INSTALL_NAME_<KEY>  <name>-<version> (relative to EXTERNAL_INSTALL_PREFIX)
#   EXTERNAL_INSTALL_DIR_<KEY>   ${EXTERNAL_INSTALL_PREFIX}/<name>-<version>
#
# Requires external_prefix.cmake and external_versions.cmake.

macro(_external_install_dir key name version)
  set(EXTERNAL_INSTALL_NAME_${key} "${name}-${version}")
  set(EXTERNAL_INSTALL_DIR_${key} "${EXTERNAL_INSTALL_PREFIX}/${name}-${version}")
endmacro()

_external_install_dir(PYTHON    python    ${EXTERNAL_VERSION_PYTHON})
_external_install_dir(QT        qt        ${EXTERNAL_VERSION_QT})
_external_install_dir(BOOST     boost     ${EXTERNAL_VERSION_BOOST})
_external_install_dir(EIGEN     eigen     ${EXTERNAL_VERSION_EIGEN})
_external_install_dir(FLANN     flann     ${EXTERNAL_VERSION_FLANN})
_external_install_dir(QHULL     qhull     ${EXTERNAL_VERSION_QHULL})
_external_install_dir(VTK       vtk       ${EXTERNAL_VERSION_VTK})
_external_install_dir(PCL       pcl       ${EXTERNAL_VERSION_PCL})
_external_install_dir(OPENCV    opencv    ${EXTERNAL_VERSION_OPENCV})
_external_install_dir(GLEW      glew      ${EXTERNAL_VERSION_GLEW})
_external_install_dir(FFTW      fftw      ${EXTERNAL_VERSION_FFTW})
_external_install_dir(LIBUSB    libusb    ${EXTERNAL_VERSION_LIBUSB})
_external_install_dir(LIBPTP2   libptp2   ${EXTERNAL_VERSION_LIBPTP2})
_external_install_dir(LZ4       lz4       ${EXTERNAL_VERSION_LZ4})
_external_install_dir(XZ        xz        ${EXTERNAL_VERSION_XZ})
_external_install_dir(OPENSSL   openssl   ${EXTERNAL_VERSION_OPENSSL})
_external_install_dir(GENICAM   genicam   ${EXTERNAL_VERSION_GENICAM})
_external_install_dir(VCPKG     vcpkg     ${EXTERNAL_VERSION_VCPKG})
_external_install_dir(FFMPEG    ffmpeg    ${EXTERNAL_VERSION_FFMPEG})
_external_install_dir(GSTREAMER gstreamer ${EXTERNAL_VERSION_GSTREAMER})
_external_install_dir(GLIB      glib      ${EXTERNAL_VERSION_GLIB})
_external_install_dir(PCAP      pcap      ${EXTERNAL_VERSION_PCAP})
