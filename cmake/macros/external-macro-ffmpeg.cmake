# - itom software - 
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2023, Institut fuer Technische Optik (ITO),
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

#https://doc.qt.io/qt-6/qtmultimedia-building-ffmpeg-windows.html
#C:\msys64\usr\bin\mintty.exe /usr/bin/env MSYSTEM=MINGW64 /bin/bash -l
# Alternative: C:\msys64\mingw64.exe

#https://github.com/Kitware/fletch/blob/master/CMake/External_FFmpeg.cmake
#https://github.com/m-ab-s/media-autobuild_suite

#
# ffmpeg fetch
#
macro(fetch_ffmpeg)
  ExternalProject_Add(
    ffmpeg-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/ffmpeg
    GIT_REPOSITORY ${EXTERNAL_REPO_FFMPEG}
    GIT_TAG n${EXTERNAL_VERSION_FFMPEG}
    GIT_SHALLOW TRUE
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND "")
endmacro()

# Converts a Windows-style path (C:/foo/bar) to the POSIX form MSYS2's bash expects
# (/c/foo/bar). Needed anywhere such a path is placed in a bash PATH-like variable,
# where the drive letter's ':' would otherwise be misparsed as a list separator.
macro(ffmpeg_win_to_msys_path outvar winpath)
  file(TO_CMAKE_PATH "${winpath}" _ffmpeg_tmp_path)
  string(REGEX REPLACE "^([A-Za-z]):/" "/\\1/" _ffmpeg_tmp_path "${_ffmpeg_tmp_path}")
  string(SUBSTRING "${_ffmpeg_tmp_path}" 1 1 _ffmpeg_tmp_drive)
  string(TOLOWER "${_ffmpeg_tmp_drive}" _ffmpeg_tmp_drive)
  string(SUBSTRING "${_ffmpeg_tmp_path}" 2 -1 _ffmpeg_tmp_rest)
  set(${outvar} "/${_ffmpeg_tmp_drive}${_ffmpeg_tmp_rest}")
  unset(_ffmpeg_tmp_path)
  unset(_ffmpeg_tmp_drive)
  unset(_ffmpeg_tmp_rest)
endmacro()

#
# FFmpeg compile
#
macro(compile_ffmpeg)
  set(proj ffmpeg-host)
  set(FFMPEG_PRIVATE_LIBRARY_PATH "home/user/local/lib")
  set(FFMPEG_PRIVATE_PKG_CONFIG "home/user/local/pkgconfig")

  if( WIN32 )
    set( FFMPEG_MSYS2_SHELL "C:/msys64/msys2_shell.cmd")  # Or bash.exe from Git

    # FFmpeg's MSVC build needs a real POSIX make. The MinGW64 toolchain only ships
    # mingw32-make.exe, a native-Windows GNU Make build that re-quotes recipe lines per
    # Windows argv conventions before handing them to the shell - this mangles FFmpeg's
    # MSVC dependency-generation awk one-liners (ffbuild/config.mak's *DEP rules) into
    # invalid scripts, so the build always fails partway through with awk syntax errors.
    if(NOT EXISTS "C:/msys64/usr/bin/make.exe")
      message(WARNING
        "MSYS2's 'make' package is not installed - the FFmpeg build will fall back to "
        "mingw32-make.exe, which is known to break FFmpeg's MSVC build (it mangles "
        "dependency-generation awk scripts in ffbuild/config.mak). "
        "Fix: run 'pacman -S make' in an MSYS2 shell (e.g. C:/msys64/msys2_shell.cmd), "
        "then re-run this build.")
    endif()

    # A plain MSYS2/MinGW64 shell does not have the MSVC toolchain on PATH (no
    # vcvarsall.bat has run), and even once it does, MSYS2 ships its own
    # /usr/bin/link.exe (a coreutils hardlink tool, unrelated to MSVC's linker) which
    # MSYS2's shell startup always places ahead of the inherited PATH. So: run
    # vcvarsall.bat first to get INCLUDE/LIB set up, then explicitly put MSVC's own
    # bin directory at the very front of PATH inside the bash session itself (not just
    # inherited), which is the only point where it can actually win over /usr/bin.
    get_filename_component(FFMPEG_MSVC_BIN_DIR "${CMAKE_LINKER}" DIRECTORY)
    ffmpeg_win_to_msys_path(FFMPEG_MSVC_BIN_DIR_POSIX "${FFMPEG_MSVC_BIN_DIR}")
    set(FFMPEG_VCVARSALL "${CMAKE_GENERATOR_INSTANCE}/VC/Auxiliary/Build/vcvarsall.bat")
    file(TO_NATIVE_PATH "${FFMPEG_VCVARSALL}" FFMPEG_VCVARSALL)

    ffmpeg_win_to_msys_path(FFMPEG_SOURCE_DIR_POSIX "${EXTERNAL_SOURCE_PREFIX}/ffmpeg")
    ffmpeg_win_to_msys_path(FFMPEG_INSTALL_DIR_POSIX "${EXTERNAL_INSTALL_PREFIX}/${proj}")
    ffmpeg_win_to_msys_path(FFMPEG_VCPKG_DOWNLOADS_POSIX "${EXTERNAL_BUILD_PREFIX}/vcpkg-host/downloads")

    set(FFMPEG_BUILD_SH "${EXTERNAL_BUILD_PREFIX}/${proj}/ffmpeg_configure_build.sh")
    file(WRITE "${FFMPEG_BUILD_SH}"
"#!/bin/bash
set -e
export PATH=\"${FFMPEG_MSVC_BIN_DIR_POSIX}:$PATH\"

# FFmpeg's x86 SIMD asm needs nasm/yasm, which this project does not fetch itself.
# Reuse the copy vcpkg already downloaded for gstreamer if there is no system one on
# PATH; otherwise configure gracefully with it disabled instead of hard-failing.
if ! command -v nasm >/dev/null 2>&1 && ! command -v yasm >/dev/null 2>&1; then
  for cand in '${FFMPEG_VCPKG_DOWNLOADS_POSIX}'/tools/nasm/*/nasm.exe; do
    if [ -x \"\$cand\" ]; then
      export PATH=\"\$(dirname \"\$cand\"):\$PATH\"
      break
    fi
  done
fi
ASM_FLAG=
if ! command -v nasm >/dev/null 2>&1 && ! command -v yasm >/dev/null 2>&1; then
  ASM_FLAG=--disable-x86asm
fi

# The mingw64 toolchain package ships GNU Make as mingw32-make.exe; there is no
# plain 'make' unless the separate MSYS 'make' package is also installed.
MAKE=make
if ! command -v make >/dev/null 2>&1 && command -v mingw32-make >/dev/null 2>&1; then
  MAKE=mingw32-make
fi

cd '${FFMPEG_SOURCE_DIR_POSIX}'
'${FFMPEG_SOURCE_DIR_POSIX}/configure' --prefix='${FFMPEG_INSTALL_DIR_POSIX}' --disable-doc --enable-network --enable-shared --toolchain=msvc \$ASM_FLAG
\"\$MAKE\" -j install
")
    ffmpeg_win_to_msys_path(FFMPEG_BUILD_SH_POSIX "${FFMPEG_BUILD_SH}")

    set(FFMPEG_BUILD_BAT "${EXTERNAL_BUILD_PREFIX}/${proj}/ffmpeg_configure_build.bat")
    file(WRITE "${FFMPEG_BUILD_BAT}"
"@echo off
call \"${FFMPEG_VCVARSALL}\" x64 || exit /b 1
rem -defterm -no-start: without these, msys2_shell.cmd opens its shell in a separate,
rem detached mintty window (since mintty.exe is present) and returns immediately with
rem exit code 0, regardless of whether the real build inside that window ever finishes
rem or succeeds. These flags make it run bash synchronously in this console instead,
rem so the real exit code and output are actually captured.
\"C:\\msys64\\msys2_shell.cmd\" -mingw64 -defterm -no-start -full-path -c \"bash '${FFMPEG_BUILD_SH_POSIX}'\"
exit /b %ERRORLEVEL%
")

    ExternalProject_Add(
    ${proj}
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/ffmpeg
    BUILD_IN_SOURCE 1   # Currently only Build in Source is runnig.
    DOWNLOAD_COMMAND ""
    DEPENDS ffmpeg-fetch
    CONFIGURE_COMMAND ${CMAKE_COMMAND} -E echo "Skipping configure step."
    BUILD_COMMAND "${FFMPEG_BUILD_BAT}"
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
    )

  else( WIN32 )
  
    if(NOT (EXISTS ${EXTERNAL_SOURCE_PREFIX}/ffmpeg/config.h))
      set(FFMPEG_CONFIGURE_SCRIPT ${EXTERNAL_SOURCE_PREFIX}/ffmpeg/configure)
      set( FFMPEG_CONFIGURE_COMMAND export LD_LIBRARY_PATH=${FFMPEG_PRIVATE_LIBRARY_PATH} PKG_CONFIG_PATH=${FFMPEG_PRIVATE_PKG_CONFIG}/usr/lib/pkgconfig && ${FFMPEG_CONFIGURE_SCRIPT} ${FFMPEG_DEBUG_CONFIGURE_ARGS})
      set( FFMPEG_BUILD_COMMAND export LD_LIBRARY_PATH=${FFMPEG_PRIVATE_LIBRARY_PATH} PKG_CONFIG_PATH=${FFMPEG_PRIVATE_PKG_CONFIG}/usr/lib/pkgconfig && cmake --build --parallel 8)
      set( FFMPEG_INSTALL_COMMAND cmake --install ${EXTERNAL_BUILD_PREFIX}/ffmpeg-host )
      
      set(FFMPEG_DEBUG_CONFIGURE_ARGS
        --prefix=${EXTERNAL_INSTALL_PREFIX}/${proj}
        --enable-x86asm
        --disable-doc
        --extra-libs=-lpthread
        --extra-libs=-ldl
        --enable-nonfree
        --enable-pic
        --enable-shared
        --enable-static
        --enable-gpl 
        --enable-libx264
        --enable-libx265
        --disable-avx512
        --disable-optimizations
        --extra-cflags=-g3
        --extra-cflags=-fno-omit-frame-pointer
        --enable-debug=3
        --extra-cflags=-fno-inline
        --disable-stripping)
    endif(NOT (EXISTS ${EXTERNAL_SOURCE_PREFIX}/ffmpeg/config.h))
    
    ExternalProject_Add(
      ${proj}
      SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/ffmpeg
      DOWNLOAD_COMMAND ""
      DEPENDS ffmpeg-fetch
      CONFIGURE_COMMAND ${FFMPEG_CONFIGURE_COMMAND}
      BUILD_COMMAND ${FFMPEG_BUILD_COMMAND}
      BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
      INSTALL_COMMAND ${FFMPEG_INSTALL_COMMAND}
      )

  add_to_env(${proj}/lib)
  ExternalProject_Add_StepTargets(ffmpeg install)
  set(EXTERNAL_DEPENDENCY_OPENCV ${EXTERNAL_DEPENDENCY_OPENCV} ffmpeg-install)
  
  endif( WIN32 )

endmacro()