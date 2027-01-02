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

# Versions of the external dependencies of the itom release v2.1.0 (2016-03-04),
# Windows x64 setup, compiled with Visual Studio 2010 (vc100).
# "setup": read from the files of the released setup,
# "kit": taken from the development kit used for the release
# (itom_development_VS2010_x64).

# Python: setup
set(EXTERNAL_VERSION_PYTHON 3.5.1)

# NumPy: setup
set(EXTERNAL_VERSION_NUMPY 1.10.4)

# Qt: setup
set(EXTERNAL_VERSION_QT 5.3.2)

# QScintilla: kit
set(EXTERNAL_VERSION_QSCINTILLA 2.8)

# OpenCV: setup
set(EXTERNAL_VERSION_OPENCV 2.4.10)

# Boost: setup
set(EXTERNAL_VERSION_BOOST 1.57.0)

# Eigen: kit
set(EXTERNAL_VERSION_EIGEN 3.0.5)

# FLANN: kit; the git repository of FLANN has no tag for 1.7.1
set(EXTERNAL_VERSION_FLANN 1.7.1)

# Qhull: kit; Qhull release 2011.1
set(EXTERNAL_VERSION_QHULL 6.2.0)
set(EXTERNAL_TAG_QHULL 2011.1)

# VTK: setup
set(EXTERNAL_VERSION_VTK 6.1.0)

# PCL: kit; development version before the release of PCL 1.8.0 (the kit is older than the release)
set(EXTERNAL_VERSION_PCL 1.8.0)

# FFTW (double): setup
set(EXTERNAL_VERSION_FFTW 3.3.3)

# libusb: used by the plugin LibUSB, version not known
