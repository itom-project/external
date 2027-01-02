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

# Versions of the external dependencies of the itom release v1.1.0 (2014-01-27),
# Windows x64 setup, compiled with Visual Studio 2010 (vc100).
# "setup": read from the files of the released setup,
# "kit": taken from the development kit used for the release
# (PCL-1.6.0-AllInOne-msvc2010-win64).

# Python: setup
set(EXTERNAL_VERSION_PYTHON 3.3.0)

# NumPy: setup
set(EXTERNAL_VERSION_NUMPY 1.7.1rc1)

# Qt: setup
set(EXTERNAL_VERSION_QT 4.8.2)

# OpenCV: setup
set(EXTERNAL_VERSION_OPENCV 2.4.6)

# Boost: kit
set(EXTERNAL_VERSION_BOOST 1.49.0)

# Eigen: kit
set(EXTERNAL_VERSION_EIGEN 3.0.3)

# FLANN: kit; the git repository of FLANN has no tag for 1.7.1
set(EXTERNAL_VERSION_FLANN 1.7.1)

# Qhull: kit; Qhull release 2011.1
set(EXTERNAL_VERSION_QHULL 6.2.0)
set(EXTERNAL_TAG_QHULL 2011.1)

# VTK: kit
set(EXTERNAL_VERSION_VTK 5.8.0)

# PCL: setup
set(EXTERNAL_VERSION_PCL 1.6.0)

# GLEW: setup
set(EXTERNAL_VERSION_GLEW 1.9.0)

# QScintilla: used by this release, version not known
