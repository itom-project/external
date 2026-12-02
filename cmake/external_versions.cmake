
# - itom software
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2020, Institut fuer Technische Optik (ITO),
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


#Version selected in compliance
set(EXTERNAL_VERSION_PYTHON 3.13.3)
set(EXTERNAL_VERSION_NUMPY 1.26.2)
set(EXTERNAL_VERSION_FFMPEG 5.1.4)
set(EXTERNAL_VERSION_GSTREAMER 1.22.12)
# GLib: used by GStreamer (glib-2.0 >= 2.62 for GStreamer 1.22).
set(EXTERNAL_VERSION_GLIB 2.86.5)
# Pinned vcpkg release tag, kept in lockstep with the baseline commit in external/vcpkg-configuration.json
set(EXTERNAL_VERSION_VCPKG 2025.12.12)
# OpenCV: latest 4.x release. OpenCV 5 splits calib3d and drops the remaining C API,
# which itom and several plugins still use.
set(EXTERNAL_VERSION_OPENCV 4.14.0)
# Qt: supported range of itom: Qt 5.11 - 6.12, see itom/AGENTS.md.
set(EXTERNAL_VERSION_QT 6.12.0)
# Since Qt 6.12, QtWebEngine has its own release cycle and version numbers
# (6.<Chromium major>.x). 6.140.0 is built against the Qt 6.12.0 modules.
# Only used for Qt >= 6.12; for older Qt, qtwebengine is a submodule of qt5.git.
set(EXTERNAL_VERSION_QTWEBENGINE 6.140.0)

# Qt Advanced Docking System: docking system of the itom main window. Supported range of
# itom: 5.1.x (the CMake package is compatible within the same major version).
set(EXTERNAL_VERSION_QTADS 5.1.1)
set(EXTERNAL_TAG_QTADS v${EXTERNAL_VERSION_QTADS})

set(EXTERNAL_VERSION_GLEW 2.2.0)
set(EXTERNAL_VERSION_EIGEN 3.4.0)
set(EXTERNAL_VERSION_FLANN 1.9.2)
set(EXTERNAL_VERSION_PCAP 1.10.4)
set(EXTERNAL_VERSION_QHULL 8.0.2)
set(EXTERNAL_VERSION_BOOST 1.91.0)
# VTK: latest release that PCL 1.15.1 supports. VTK >= 9.6 needs PCL changes that are
# not released yet (only on PCL master, e.g. "Add x11 on linux when vtk 9.6+").
set(EXTERNAL_VERSION_VTK 9.5.2)
# PCL: 1.15.1 is the latest release. It does not build pcl_outofcore with Boost >= 1.89
# (Boost::system), therefore BUILD_outofcore is disabled in external-macro-pcl.cmake.
set(EXTERNAL_VERSION_PCL 1.15.1)

# libusb-cmake tags are v<libusb version>-<revision>; there is no tag for 1.0.26.
set(EXTERNAL_VERSION_LIBUSB 1.0.27)
set(EXTERNAL_TAG_LIBUSB v${EXTERNAL_VERSION_LIBUSB}-1)
