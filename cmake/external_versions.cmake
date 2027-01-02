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

# Versions of the external dependencies of the itom release v4.3.0 (2024-11-09),
# Windows x64 setup, compiled with Visual Studio 2019 (vc142).
# "setup": read from the files of the released setup,
# "kit": taken from the development kit used for the release
# (itom_development_VS2019_Qt5.15.2_x64).

# Python: setup
set(EXTERNAL_VERSION_PYTHON 3.12.4)

# NumPy: setup
set(EXTERNAL_VERSION_NUMPY 1.26.4)

# Qt: setup
set(EXTERNAL_VERSION_QT 5.15.2)

# OpenCV: setup
set(EXTERNAL_VERSION_OPENCV 4.10.0)

# Boost: kit
set(EXTERNAL_VERSION_BOOST 1.77.0)

# Eigen: kit
set(EXTERNAL_VERSION_EIGEN 3.4.0)

# FLANN: kit
set(EXTERNAL_VERSION_FLANN 1.9.1)

# Qhull: kit; Qhull release 2020.2
set(EXTERNAL_VERSION_QHULL 8.0.2)

# VTK: kit
set(EXTERNAL_VERSION_VTK 9.0.3)

# PCL: setup
set(EXTERNAL_VERSION_PCL 1.12.0)

# FFTW (double): setup
set(EXTERNAL_VERSION_FFTW 3.3.5)

# GenApi (GenICam): setup; only major.minor is known (GenApi_MD_VC141_v3_4.dll)
set(EXTERNAL_VERSION_GENAPI 3.4)

# libusb: setup
set(EXTERNAL_VERSION_LIBUSB 1.0.27)
