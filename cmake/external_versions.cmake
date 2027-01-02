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

# Versions of the external dependencies of the itom release v3.2.1 (2019-06-14),
# Windows x64 setup, compiled with Visual Studio 2015 (vc140).
# "setup": read from the files of the released setup,
# "kit": taken from the development kit used for the release
# (itom_development_VS2015_Qt5.10.1_x64).

# Python: setup
set(EXTERNAL_VERSION_PYTHON 3.7.2)

# NumPy: setup
set(EXTERNAL_VERSION_NUMPY 1.16.2)

# Qt: setup
set(EXTERNAL_VERSION_QT 5.10.1)

# OpenCV: setup
set(EXTERNAL_VERSION_OPENCV 3.4.5)

# Boost: setup
set(EXTERNAL_VERSION_BOOST 1.69.0)

# Eigen: kit
set(EXTERNAL_VERSION_EIGEN 3.3.7)

# FLANN: kit
set(EXTERNAL_VERSION_FLANN 1.9.1)

# Qhull: kit; Qhull release 2015.2
set(EXTERNAL_VERSION_QHULL 7.2.0)

# VTK: setup
set(EXTERNAL_VERSION_VTK 8.2.0)

# PCL: setup; the kit reports 1.9.1-dev
set(EXTERNAL_VERSION_PCL 1.9.1)

# FFTW (double): setup
set(EXTERNAL_VERSION_FFTW 3.3.7)

# FFTW (single): setup
set(EXTERNAL_VERSION_FFTW_FLOAT 3.3.5)

# GenApi (GenICam): setup
set(EXTERNAL_VERSION_GENAPI 3.1.0)

# OpenSSL: setup
set(EXTERNAL_VERSION_OPENSSL 1.0.2n)

# libusb: used by the plugin LibUSB, version not known
