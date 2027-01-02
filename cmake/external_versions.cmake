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

# Versions of the external dependencies of the itom release v3.0.0 (2017-04-12),
# Windows x64 setup, compiled with Visual Studio 2013 (vc120).
# "setup": read from the files of the released setup,
# "kit": taken from the development kit used for the release
# (itom_development_VS2013_Qt5.6.1_x64).

# Python: setup
set(EXTERNAL_VERSION_PYTHON 3.6.1)

# NumPy: setup
set(EXTERNAL_VERSION_NUMPY 1.11.3)

# Qt: setup; Qt 5.6.1-1
set(EXTERNAL_VERSION_QT 5.6.1)
set(EXTERNAL_TAG_QT v5.6.1-1)

# QScintilla: kit
set(EXTERNAL_VERSION_QSCINTILLA 2.9.1)

# OpenCV: setup
set(EXTERNAL_VERSION_OPENCV 3.1.0)

# Boost: setup
set(EXTERNAL_VERSION_BOOST 1.60.0)

# Eigen: kit
set(EXTERNAL_VERSION_EIGEN 3.2.7)

# FLANN: kit; the git repository of FLANN has no tag for 1.7.1
set(EXTERNAL_VERSION_FLANN 1.7.1)

# Qhull: kit; Qhull release 2015.2
set(EXTERNAL_VERSION_QHULL 7.2.0)

# VTK: setup
set(EXTERNAL_VERSION_VTK 7.0.0)

# PCL: kit
set(EXTERNAL_VERSION_PCL 1.8.0)

# GLEW: kit
set(EXTERNAL_VERSION_GLEW 1.13.0)

# FFTW (double): setup
set(EXTERNAL_VERSION_FFTW 3.3.5)

# GenApi (GenICam): setup
set(EXTERNAL_VERSION_GENAPI 3.0.1)

# libusb: used by the plugin LibUSB, version not known
