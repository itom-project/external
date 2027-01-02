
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
set(EXTERNAL_VERSION_PYTHON 3.13.8)

set(EXTERNAL_VERSION_FFMPEG 5.1.4)
set(EXTERNAL_VERSION_GSTREAMER 1.22.12)
# GLib: used by GStreamer (glib-2.0 >= 2.62 for GStreamer 1.22).
set(EXTERNAL_VERSION_GLIB 2.86.5)
# Pinned vcpkg release tag, kept in lockstep with the baseline commit in external/vcpkg-configuration.json
set(EXTERNAL_VERSION_VCPKG 2025.12.12)
set(EXTERNAL_VERSION_OPENCV 5.1.0)
# Qt: supported range of itom: Qt 5.11 - 6.12, see itom/AGENTS.md.
set(EXTERNAL_VERSION_QT 6.12.0)
# Since Qt 6.12, QtWebEngine has its own release cycle and version numbers
# (6.<Chromium major>.x). 6.140.0 is built against the Qt 6.12.0 modules.
# Only used for Qt >= 6.12; for older Qt, qtwebengine is a submodule of qt5.git.
# After changing EXTERNAL_VERSION_QT or EXTERNAL_VERSION_QTWEBENGINE: check the source
# patches in cmake/patches/qtwebengine-*.cmake (configure prints a reminder).
set(EXTERNAL_VERSION_QTWEBENGINE 6.140.0)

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

# FFTW: tag fftw-<version> of github.com/FFTW/fftw3
set(EXTERNAL_VERSION_FFTW 3.3.11)
# Linux, macOS: OCaml tools to generate the FFTW codelets, built if ocamlbuild is not installed
# (see external-macro-ocaml.cmake; tags <version>, findlib-<version>, <version>, v<version>)
set(EXTERNAL_VERSION_OCAML 5.5.2)
set(EXTERNAL_VERSION_OCAMLFIND 1.9.8)
set(EXTERNAL_VERSION_OCAMLBUILD 0.16.1)
set(EXTERNAL_VERSION_OCAML_NUM 1.6)

# GenICam: version of the EMVA GenICam package (GenICam_Package_<version>.zip) and of
# the GenApi reference implementation contained in it. The source code of the reference
# implementation is only available to members of the EMVA GenICam working group, so the
# platform specific binary packages (Runtime + SDK) of the package are used.
# EXTERNAL_HASH_GENICAM: SHA256 of the package zip.
set(EXTERNAL_VERSION_GENICAM 2026.07)
set(EXTERNAL_VERSION_GENAPI 3.5.1)
set(EXTERNAL_HASH_GENICAM e74b8d982c3e7697399b03c254b6e8c596eddf0279959eba7de18734e279b64f)

# libusb-cmake tags are v<libusb version>-<revision of libusb-cmake>, e.g. v1.0.30-0;
# check the existing tags when changing the version (there is no tag for 1.0.26).
set(EXTERNAL_VERSION_LIBUSB 1.0.30)
set(EXTERNAL_REVISION_LIBUSB_CMAKE 0)
set(EXTERNAL_TAG_LIBUSB v${EXTERNAL_VERSION_LIBUSB}-${EXTERNAL_REVISION_LIBUSB_CMAKE})

# libptp2: the git repository of the author has no tags, 1.2.0 is the commit
# "libptp2 1.2.0 released". Changing it: check cmake/patches/libptp2.
set(EXTERNAL_VERSION_LIBPTP2 1.2.0)
set(EXTERNAL_TAG_LIBPTP2 44e8ca65d8d47e9707f83e82abb5ece6f9018123)

# macOS only: libraries that are taken from the system package manager on Linux and from
# vcpkg (lz4) or the CPython build (OpenSSL, xz) on Windows. On macOS they are built as
# universal libraries, since the libraries of Homebrew only exist for one architecture.
set(EXTERNAL_VERSION_LZ4 1.10.0)
set(EXTERNAL_VERSION_XZ 5.8.5)
set(EXTERNAL_VERSION_OPENSSL 3.5.10)
