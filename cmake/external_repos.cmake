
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

# Repository locations
set(EXTERNAL_REPO_PYTHON https://github.com/python/cpython.git)
set(EXTERNAL_REPO_QT https://github.com/qt/qt5.git)
# Since Qt 6.12, QtWebEngine is released separately (not part of qt5.git any more)
set(EXTERNAL_REPO_QTWEBENGINE https://github.com/qt/qtwebengine.git)
set(EXTERNAL_REPO_OPENCV https://github.com/opencv/opencv.git)
set(EXTERNAL_REPO_FFMPEG https://github.com/FFmpeg/FFmpeg.git)
set(EXTERNAL_REPO_GSTREAMER https://github.com/GStreamer/gstreamer.git)
set(EXTERNAL_REPO_VCPKG https://github.com/microsoft/vcpkg.git)

set(EXTERNAL_REPO_GLIB https://gitlab.gnome.org/GNOME/glib.git)

set(EXTERNAL_REPO_GLEW https://github.com/nigels-com/glew/releases/download/glew-${EXTERNAL_VERSION_GLEW}/glew-${EXTERNAL_VERSION_GLEW}.zip)
set(EXTERNAL_REPO_EIGEN https://gitlab.com/libeigen/eigen.git)
set(EXTERNAL_REPO_FLANN https://github.com/flann-lib/flann.git)
set(EXTERNAL_REPO_PCAP https://github.com/the-tcpdump-group/libpcap.git)
set(EXTERNAL_REPO_QHULL https://github.com/qhull/qhull.git)
set(EXTERNAL_REPO_BOOST https://github.com/boostorg/boost.git)
set(EXTERNAL_REPO_VTK https://gitlab.kitware.com/vtk/vtk.git)
set(EXTERNAL_REPO_PCL https://github.com/PointCloudLibrary/pcl.git)
# FFTW: the git repository does not contain the generated codelets, they are generated
# by script/fftw_generate_codelets.py (OCaml required).
set(EXTERNAL_REPO_FFTW https://github.com/FFTW/fftw3.git)
# Linux, macOS: OCaml tools for the generation of the FFTW codelets (external-macro-ocaml.cmake)
set(EXTERNAL_REPO_OCAML https://github.com/ocaml/ocaml.git)
set(EXTERNAL_REPO_OCAMLFIND https://github.com/ocaml/ocamlfind.git)
set(EXTERNAL_REPO_OCAMLBUILD https://github.com/ocaml/ocamlbuild.git)
set(EXTERNAL_REPO_OCAML_NUM https://github.com/ocaml/num.git)
set(EXTERNAL_REPO_LIBUSB https://github.com/libusb/libusb-cmake.git)
set(EXTERNAL_REPO_LIBPTP2 https://github.com/emsi/libptp2.git)
# Release Cycle of GeniCam probably related to Debian: So probably Month 04 and yearly Releases 3->2023, 4->2024
set(EXTERNAL_REPO_GENICAM https://www.emva.org/wp-content/uploads/GenICam_Package_${EXTERNAL_VERSION_GENICAM}.zip)
set(EXTERNAL_REPO_LZ4 https://github.com/lz4/lz4.git)
set(EXTERNAL_REPO_XZ https://github.com/tukaani-project/xz.git)
set(EXTERNAL_REPO_OPENSSL https://github.com/openssl/openssl.git)
