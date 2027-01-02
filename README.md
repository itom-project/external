# itom-external project #

Welcome to the open source software **itom**. It allows operating measurement systems with multiple hardware components, like cameras, AD-converters, actuators, motor stages as well as handling your lab automation. The graphical user interface provides a quick and easy access to all components, complex measurement tasks and algorithms can be scripted using the embedded python scripting language and self-defined user interfaces finally provide a possibility to adapt **itom** to your special needs. External hardware or algorithms are added to **itom** by an integrated plugin system.

In order to learn more about **itom**, see the official homepage [itom.bitbucket.io](http://itom.bitbucket.io) or read the [user documentation](http://itom.bitbucket.io/latest/docs/).

### What is this repository for? ###

This repository contains the CMake superbuild of the external dependencies of the
**itom-project**. Every external is downloaded, built and installed to
`itomProject/3rdParty/<platform>/<name>-<version>` (e.g.
`3rdParty/Win11x64/qt-6.12.0`, `3rdParty/Ubuntu2604/opencv-5.1.0`; QtWebEngine is
installed into the Qt directory), unless it is already installed there. The versions
are defined in `cmake/external_versions.cmake`.

The installed externals do not belong to a build directory: all build directories
(e.g. Debug and Release) use the same `3rdParty` directory, and prebuilt externals
(e.g. downloaded binaries for Windows) can be placed there instead of building them
(`BUILD_ITOM_EXTERNAL=OFF`). On Linux, the libraries find each other relative to
their own location (`$ORIGIN`), so the directory can be moved.

On Windows, Boost, VTK and PCL are installed in Release and Debug, since Debug builds of
itom need the Debug libraries (otherwise, the designer plugin vtk3dVisualizer crashes in
Debug). Installations without the Debug libraries are still accepted. To add them, delete
the folders `boost-*`, `qhull-*`, `vtk-*` and `pcl-*` in `3rdParty/<platform>` and, if the
externals were built in this build directory before, the folders `boost-host`, `qhull-host`,
`vtk-host` and `pcl-host` in `<build>/external/Stamp/<platform>`. Then configure and build
the externals again.

Downloads and sources are shared between platforms, build and install directories are
separated per platform (in preparation for cross compilation):

    itomProject/3rdParty/                    EXTERNAL_INSTALL_ROOT
        <platform>/<name>-<version>
    <build>/external/
        Download/<project>                   shared
        Source/<name>                        shared
        Build/<platform>/<project>
        Stamp/<platform>/<project>

With `ENABLE_ITOM_EXTERNAL=ON`, itom, plugins and designer plugins find the packages
of the externals (Qt, OpenCV, PCL, VTK, Boost, Eigen, FLANN, Qhull, Python, ...) only
in `3rdParty/<platform>` (`EXTERNAL_FIND_ONLY_INSTALLED`, see
`cmake/external_use_installed.cmake`); the configuration fails if one of them is
found elsewhere. System libraries (e.g. OpenGL, X11) are still found in the system.

The platform name `EXTERNAL_PLATFORM_NAME` is detected from the target system
(Windows: `Win<10|11><arch>`, e.g. `Win11x64`; Linux: `<ID><VERSION_ID>` from
`/etc/os-release`, e.g. `Ubuntu2604`, plus the architecture if it is not x86_64; macOS:
`macOS<deployment target><arch>`, e.g. `macOS14universal`). For cross compilation, the toolchain file sets it.

| External    | Windows | Linux | Used by                                                       |
| ----------- | :-----: | :---: | --------------------------------------------------------------|
| Qt          |    X    |   X   | itom, plugins, designer plugins                               |
| QtWebEngine |    X    |   X   | help viewer, plotlyPlot designer plugin (always built)        |
| Python      |    X    |   X   | itom's embedded Python                                        |
| OpenCV      |    X    |   X   | itom, plugins (e.g. OpenCVGrabber)                            |
| VTK         |    X    |   X   | PCL, vtk3dVisualizer designer plugin                          |
| PCL         |    X    |   X   | point cloud support in itom, PclTools plugin                  |
| Boost       |    X    |   X   | PCL                                                           |
| Eigen       |    X    |   X   | PCL                                                           |
| FLANN       |    X    |   X   | PCL                                                           |
| qhull       |    X    |   X   | PCL                                                           |
| GLEW        |    X    |   X   | dispWindow plugin                                             |
| FFTW        |    X    |   X   | FFTWfilters plugin, private plugin WavePropagationMethods     |
| libusb      |    X    |   X   | USB plugins (e.g. LibUSB, AvantesAvaSpec, CyUSB, DslrRemote2) |
| libptp2     |    X    |   X   | DslrRemote2 plugin                                            |
| GenICam     |    X    |   X   | GenICam plugin                                                |
| FFmpeg      |    –    |   X   | OpenCV video I/O backend                                      |
| GStreamer   |    –    |   X   | OpenCV video I/O backend (optional)                           |
| GLib        |    –    |   X   | GStreamer (only built if the system has no GLib)              |

FFmpeg, GStreamer and GLib are not built on Windows: OpenCV uses the video backends of
Windows there (see [OpenCV video I/O](#opencv-video-io)).

FFTW is built from the tag `fftw-3.3.11` of
[github.com/FFTW/fftw3](https://github.com/FFTW/fftw3). The git repository does not contain
the FFT codelets: before the CMake configure step, `script/fftw_generate_codelets.py` builds
the OCaml code generator `genfft` and generates the codelets according to the rules of the
FFTW `Makefile.am` files (no autotools or make required, but OCaml, see the requirements
of [Windows](#requirements) and [Ubuntu](#required-packages)). On Linux and macOS, if
`ocamlbuild` is not installed, OCaml 5.5.2, findlib, ocamlbuild and num are built from source (about
3 minutes, targets `ocaml-tool`, `findlib-tool`, `ocamlbuild-tool`, `num-tool`) and
installed into the build directory (`Build/<platform>/ocaml-tools`), not into `3rdParty`:
they are only needed to generate the codelets. The double (`fftw3`) and single
precision libraries (`fftw3f`) are built, each including the thread functions. FFTW is
licensed under the GPL: it is only installed to `3rdParty` for the plugins that use it and
is not part of the itom packages.

libptp2 (control of digital cameras via PTP) is built from the commit "libptp2 1.2.0
released" of [github.com/emsi/libptp2](https://github.com/emsi/libptp2), the repository of
its author, which has no tags. libptp2 only has an autotools build: a CMake project and
the headers generated by autotools are added, and a few lines of the sources are changed
(`cmake/patches/libptp2`). libptp2 is licensed under the GPL (version 2 or later):
plugins that use it have to be licensed under the GPL, too.

GenICam is the only external that is not built from source: the source code of the
GenICam (GenApi) reference implementation is only available to members of the EMVA
GenICam working group. Therefore the platform specific binary packages (Runtime + SDK)
of the public [EMVA GenICam package](https://www.emva.org/standards-technology/genicam/genicam-downloads/)
are downloaded and extracted (package 2026.07, GenApi 3.5.1; `EXTERNAL_VERSION_GENICAM`
and `EXTERNAL_VERSION_GENAPI` in `cmake/external_versions.cmake`).

### Versions of itom v5.0.0-dev ###

The tag `v5.0.0-dev` marks the externals of the current development version of **itom**.
They are defined in `cmake/external_versions.cmake`:

| Dependency  | Version                | Platforms    | Git tag                                                    |
| ----------- | ---------------------- | ------------ | ---------------------------------------------------------- |
| Python      | 3.13.8                 | all          | `v3.13.8` of https://github.com/python/cpython             |
| Qt          | 6.12.0                 | all          | `v6.12.0` of https://github.com/qt/qt5                     |
| QtWebEngine | 6.140.0                | all          | `v6.140.0` of https://github.com/qt/qtwebengine            |
| OpenCV      | 5.1.0                  | all          | `5.1.0` of https://github.com/opencv/opencv                |
| Boost       | 1.91.0                 | all          | `boost-1.91.0` of https://github.com/boostorg/boost        |
| Eigen       | 3.4.0                  | all          | `3.4.0` of https://gitlab.com/libeigen/eigen               |
| FLANN       | 1.9.2                  | all          | `1.9.2` of https://github.com/flann-lib/flann              |
| Qhull       | 8.0.2                  | all          | `v8.0.2` of https://github.com/qhull/qhull                 |
| VTK         | 9.5.2                  | all          | `v9.5.2` of https://gitlab.kitware.com/vtk/vtk             |
| PCL         | 1.15.1                 | all          | `pcl-1.15.1` of https://github.com/PointCloudLibrary/pcl   |
| GLEW        | 2.2.0                  | all          | release `glew-2.2.0` of https://github.com/nigels-com/glew |
| FFTW        | 3.3.11                 | all          | `fftw-3.3.11` of https://github.com/FFTW/fftw3             |
| libusb      | 1.0.30                 | all          | `v1.0.30-0` of https://github.com/libusb/libusb-cmake      |
| libptp2     | 1.2.0                  | all          | commit `44e8ca6` of https://github.com/emsi/libptp2        |
| GenICam     | 2026.07 (GenApi 3.5.1) | all          | – (package of the EMVA)                                    |
| vcpkg       | 2025.12.12             | Windows      | `2025.12.12` of https://github.com/microsoft/vcpkg         |
| FFmpeg      | 5.1.4                  | Linux, macOS | `n5.1.4` of https://github.com/FFmpeg/FFmpeg               |
| GStreamer   | 1.22.12                | Linux, macOS | `1.22.12` of https://github.com/GStreamer/gstreamer        |
| GLib        | 2.86.5                 | Linux, macOS | `2.86.5` of https://gitlab.gnome.org/GNOME/glib            |
| lz4         | 1.10.0                 | macOS        | `v1.10.0` of https://github.com/lz4/lz4                    |
| xz          | 5.8.5                  | macOS        | `v5.8.5` of https://github.com/tukaani-project/xz          |
| OpenSSL     | 3.5.10                 | macOS        | `openssl-3.5.10` of https://github.com/openssl/openssl     |

NumPy and the other Python packages (`EXTERNAL_PYTHON_PIP_PACKAGES`) have no fixed version:
pip installs the latest ones when Python is built. On Linux and macOS, OCaml 5.5.2, findlib
1.9.8, ocamlbuild 0.16.1 and num 1.6 are only used to build FFTW.

The versions of the itom releases v1.0.11 to v4.3.0 are documented in the same way in the
commits with the tags of these releases, e.g. `git show v4.3.0:README.md`.

### How do I get set up? ###

Clone this repository:

    git clone git@github.com:itom-project/xternal.git

or use the main project for an all-in-one build of the externals, **itom** core,
**plugins** and **designerplugins** (all submodules):

    git clone --recursive --remote git@github.com:itom-project/itom.git
    cd itom
    git submodule foreach --recursive git checkout master

The externals are built as part of **itomProject** (the umbrella repository containing
this repository as submodule `external`).

### Building ###

The build works the same way on all platforms:

    cmake -S itomProject -B itomProject/build \
          -DENABLE_ITOM_EXTERNAL=ON -DBUILD_ITOM_EXTERNAL=ON
    cmake --build itomProject/build --config Release --parallel 1
    cmake -S itomProject -B itomProject/build     # externals are found now

Every external project uses `EXTERNAL_PARALLEL_JOBS` jobs itself, therefore the top level
build runs them one after another (`--parallel 1`). As long as an external is missing,
configuring itomProject stops after the external projects; after a successful build, the
second configure run finds them and continues with itom, plugins and designer plugins.
Qt (including QtWebEngine) is always built first; the other externals wait for it.

#### CMake options ####

| Option                               | Default                | Meaning                                                                                      |
| ------------------------------------ | ---------------------- | -------------------------------------------------------------------------------------------- |
| `EXTERNAL_PARALLEL_JOBS`             | number of cores        | maximum parallel jobs of every external build (also Qt / QtWebEngine), see [Memory](#memory) |
| `EXTERNAL_QT_PARALLEL_JOBS`          | empty (RAM)            | parallel jobs of the Qt build, empty: depending on the available RAM, see [Memory](#memory)  |
| `EXTERNAL_QTWEBENGINE_PARALLEL_JOBS` | empty (RAM)            | parallel jobs of the QtWebEngine build, empty: depending on the available RAM                |
| `EXTERNAL_WITH_GSTREAMER`            | `ON`                   | find or build GStreamer and enable it in OpenCV (Linux only)                                 |
| `EXTERNAL_FFMPEG_GPL`                | `OFF`                  | Linux: FFmpeg under the GPL with x264 and x265 (H.264/H.265 encoders), default: LGPL;        |
|                                      |                        | ignored on macOS and with `EXTERNAL_EXPORT`, see [FFmpeg](#ffmpeg-and-gstreamer)             |
| `EXTERNAL_WITH_GLEW`                 | `ON`                   | find or build GLEW                                                                           |
| `EXTERNAL_WITH_FFTW`                 | `ON`                   | build FFTW (GPL, only for plugins)                                                           |
| `EXTERNAL_WITH_LIBPTP2`              | `ON`                   | build libptp2 (GPL, only for the plugin DslrRemote2)                                         |
| `EXTERNAL_UPDATE_DISCONNECTED`       | `ON`                   | do not git-update the checkouts on every build; set `OFF` once after changing a version      |
| `EXTERNAL_FORCE_BUILD`               | `OFF`                  | build and install every external again on each build (only for development of the externals) |
| `EXTERNAL_REGISTER_LD_PATHS`         | `OFF`                  | Linux: register the library directories in `/etc/ld.so.conf.d` (calls sudo)                  |
| `EXTERNAL_MSYS2_ROOT`                | `C:/msys64`            | Windows: MSYS2 installation that is hidden from all builds, if installed                     |
| `EXTERNAL_PLATFORM_NAME`             | detected               | platform directory below `Build`, `Stamp` and `3rdParty` (e.g. `Win11x64`, `Ubuntu2604`);    |
|                                      |                        | set by the toolchain file for cross compilation                                              |
| `EXTERNAL_INSTALL_ROOT`              | `itomProject/3rdParty` | root directory of the installed (built or downloaded) externals                              |
| `EXTERNAL_FIND_ONLY_INSTALLED`       | `ON`                   | find the packages of the externals only in `EXTERNAL_INSTALL_ROOT/<platform>`                |
| `EXTERNAL_CLEAN_BUILD`               | `1`                    | disk space: `1` keep everything; `2` delete `Build/<platform>/<project>` after               |
|                                      |                        | its installation; `3` also delete `Source/<name>` (only the installation in                  |
|                                      |                        | `3rdParty` is kept); `4` like `3`, and the installed files that itom does not need           |
|                                      |                        | are removed as well (step `prune`, see [Export](#export))                                    |
| `EXTERNAL_EXPORT`                    | `OFF`                  | Windows x64, Linux, macOS: remove the installed files that itom does not need;               |
|                                      |                        | target `external_export` packs `3rdParty/<platform>` into one archive, see [Export](#export) |
| `EXTERNAL_DOWNLOAD_PREBUILT`         | `ON`                   | download the prebuilt externals of this platform instead of building them,                   |
|                                      |                        | if available and `3rdParty/<platform>` does not exist yet,                                   |
|                                      |                        | see [Prebuilt externals](#prebuilt-externals)                                                |
| `EXTERNAL_PREBUILT_TAG`              | latest Git tag         | release whose prebuilt externals are downloaded                                              |
|                                      |                        | (`EXTERNAL_PREBUILT_URL`: `https://github.com/itom-project/external/releases/download`)      |
| `EXTERNAL_OSX_ARCHITECTURES`         | `arm64;x86_64`         | macOS: architectures of the externals; two build universal binaries (`macOS<ver>universal`)  |

#### Export ####

With `-DEXTERNAL_EXPORT=ON` (Windows x64, Linux and macOS), the installed externals can be passed to
other developers, so that they do not have to build them themselves:

1. Every external project removes the files of its installation that are neither needed
   for the configuration nor for the build of itom, its plugins and designer plugins, nor
   at runtime, directly after its installation (step `prune`): the documentation, SBOM
   files, `__pycache__` folders, the test suite of Python (`Lib/test`) and the static
   libraries of Qt's QML tooling (QML language server, linter, formatter, qmltc; about
   1.5 GB). Together about 1.9 GB of 5.7 GB. The same step runs with
   `-DEXTERNAL_CLEAN_BUILD=4`, without the export target.
2. The target `external_export` removes these files from the whole folder
   `3rdParty/<platform>`, also from externals installed before, and packs it into
   `3rdParty/itom-3rdParty-<tag>-<platform>.tar.xz` (`<tag>`: latest Git tag of this repository, e.g. `v5.0.0-dev`; with the checksum file `.sha256`):

   ```powershell
   cmake --build <build dir> --config Release --target external_export
   ```

   macOS: before packing, `script/external_relocate_macho.cmake` makes the installation
   relocatable: install names into `3rdParty/<platform>` become `@rpath/<name>`, the
   dependencies and rpaths into it `@loader_path/<relative path>`; changed files are signed
   again (ad hoc). Dependencies outside the installation that are not part of macOS (e.g.
   a library of Homebrew) are reported.

   Linux: the ELF files are already relocatable (step `relocate`, `$ORIGIN`). Before
   packing, `script/external_check_elf.cmake` checks that they find their dependencies
   without `LD_LIBRARY_PATH`, warns about libraries of the system that are used instead of
   the same library of the installation (missing RUNPATH), and lists the Ubuntu packages of
   the needed system libraries (see [Prebuilt externals on Ubuntu](#prebuilt-externals-on-ubuntu)).
   Build the externals for the export in Release (`-DCMAKE_BUILD_TYPE=Release`; on Linux, the
   externals are built with the build type of itomProject, Debug builds with debug
   information are several GB larger).

   FFmpeg is always built under the LGPL for the export (`EXTERNAL_FFMPEG_GPL` is
   ignored), see [FFmpeg and GStreamer](#ffmpeg-and-gstreamer).

Both steps are also available as scripts, e.g. for an existing `3rdParty` folder:

```powershell
# only list what would be removed
cmake -DINSTALL_PREFIX=<itomProject>/3rdParty/Win11x64 -DDRY_RUN=ON -P script/external_prune_install.cmake
# remove the files and pack 3rdParty/Win11x64 (options: see the header of the script)
cmake -DINSTALL_PREFIX=<itomProject>/3rdParty/Win11x64 -P script/external_export.cmake
```

The archive is extracted in the folder `3rdParty` (e.g. with `cmake -E tar xf
itom-3rdParty-v5.0.0-dev-Win11x64.tar.xz` or with `tar.exe` of Windows) and restores
`3rdParty/Win11x64`.
To publish it, upload the archive and its `.sha256` file as assets of the GitHub release
`<tag>` of this repository; then they are downloaded automatically (see below).

#### Prebuilt externals ####

With `EXTERNAL_DOWNLOAD_PREBUILT=ON` (default), the configuration first checks whether
prebuilt externals are published for the current tag and platform, i.e. whether
`https://github.com/itom-project/external/releases/download/<tag>/itom-3rdParty-<tag>-<platform>.tar.xz`
exists (e.g. `itom-3rdParty-v5.0.0-dev-Win11x64.tar.xz`, about 600 MB). If so, it is
downloaded to `<build>/external/Download/itom-3rdParty`, its SHA256 checksum is checked,
and it is extracted to `3rdParty/<platform>`. The absolute paths of the machine that
created the archive (in `*.cmake` and `*.pc` files, on Linux/macOS also in scripts such as
`bin/*-config` and Python's `_sysconfigdata*.py`) are replaced by the local path. The
following checks then find the externals and only build those that are missing or have
another version.

- The download is only done if `3rdParty/<platform>` does not exist or is empty; installed
  externals are never overwritten. Delete or rename the folder to download them again.
- Prebuilt externals are published for Windows 11 x64 (`Win11x64`), Ubuntu 26.04 x86_64
  (`Ubuntu2604`, see [Prebuilt externals on Ubuntu](#prebuilt-externals-on-ubuntu)) and
  macOS 14.4 or newer, arm64 and x86_64 (`macOS14universal`). On Linux, the platform name
  contains the distribution and its version, so the archive is only used on the same
  release (e.g. not on Ubuntu 24.04 or Debian).
- If no archive exists (e.g. on another Linux distribution or for a tag without prebuilt
  externals) or the download fails, the externals are built as before.
- `<tag>` is the latest Git tag of this repository (`git describe --tags --abbrev=0 --first-parent`), or
  `EXTERNAL_PREBUILT_TAG`. `-DEXTERNAL_DOWNLOAD_PREBUILT=OFF` never downloads.
- If `Python3_EXECUTABLE` is not set, the installed (e.g. downloaded) Python is also the
  Python interpreter of the external build, so no separate Python installation is needed.
- Like all other externals, Python, libusb and GenICam are only built if they are not
  installed yet (or with `EXTERNAL_FORCE_BUILD`).
- With `EXTERNAL_CLEAN_BUILD` >= 3, the downloaded archive is deleted after extraction.

#### Memory ####

QtWebEngine (Chromium) needs about 2-4 GB RAM per compile job, and Qt's precompiled
headers need a lot of memory with MSVC, too (with 32 GB RAM, 24 jobs ran out of memory
while compiling Qt with MSVC, `C1076: internal heap limit reached`, 12 jobs work).
Therefore the number of jobs of Qt and QtWebEngine depends on the RAM that is
*available* when their configure and build steps start (script
`script/external_qt_jobs.cmake`): (available RAM - 1 GB) / RAM per job, at least 1 and at
most `EXTERNAL_PARALLEL_JOBS`. Memory used by other programs reduces the number of jobs.

| Build       | RAM per job | 8 GB available | 16 GB available | 32 GB available |
| ----------- | ----------- | -------------- | --------------- | --------------- |
| Qt          | 2.5 GB      | 2              | 6               | 12              |
| QtWebEngine | 3 GB        | 2              | 5               | 10              |

The build log shows the chosen number (`Parallel jobs: ... MB RAM available ...`).
`-DEXTERNAL_QT_PARALLEL_JOBS=<n>` and `-DEXTERNAL_QTWEBENGINE_PARALLEL_JOBS=<n>` set them
explicitly. If other externals run out of memory, limit all builds with
`-DEXTERNAL_PARALLEL_JOBS=10` (Linux script: `--jobs 10`). If the build was killed,
re-run the build command; finished steps are not repeated. `-UEXTERNAL_PARALLEL_JOBS`
returns to the number of cores.

#### Library path ####

Before running itom, add the library directories of the externals to the library path:

    source <build>/external/itom_external_env.sh        # Linux, macOS (DYLD_FALLBACK_LIBRARY_PATH)
    call <build>\external\itom_external_env.bat         # Windows

#### OpenCV video I/O ####

| Platform | Video I/O backends of OpenCV (`videoio`)                                                             |
| -------- | ---------------------------------------------------------------------------------------------------- |
| Windows  | Media Foundation (MSMF) and DirectShow (DSHOW), both part of Windows                                 |
| Linux    | FFmpeg (video files and streams), GStreamer (pipelines, e.g. network streams and V4L2 cameras), V4L2 |
| macOS    | FFmpeg, GStreamer (without V4L2), AVFoundation                                                       |

On Windows, OpenCV is configured with `WITH_FFMPEG=OFF`, `WITH_GSTREAMER=OFF` and
`OPENCV_FFMPEG_SKIP_DOWNLOAD=ON`, so it also does not download its prebuilt FFmpeg plugin.
On Linux, OpenCV finds FFmpeg and GStreamer via pkg-config.


### Building on Windows ###

Tested on Windows 11 with Visual Studio Community 2026 (MSVC 14.52, toolset v145) and
CMake 4.5.

#### Requirements ####

* **Visual Studio 2026** with the C++ toolset v145 and the Windows 11 SDK:

      winget install -e --id Microsoft.VisualStudio.Community --override "--passive --norestart --add Microsoft.VisualStudio.Component.VC.CoreIde --add Microsoft.VisualStudio.Component.VC.14.52.18.0.x86.x64 --add Microsoft.VisualStudio.Component.Windows11SDK.26100"

**QtWebengine** need additionalley flex/bison, gperf and Node js. Install it accordingly with winget.

    winget install -e --id WinFlexBison.win_flex_bison; winget install -e --id oss-winget.gperf; winget install -e --id OpenJS.NodeJS.LTS

* **CMake** 4.x and **Git**.

    winget install -e --id Kitware.CMake
    winget install -e --id Git.Git

* **OCaml** (opam with `ocamlbuild`, `ocamlfind` and `num`) for **FFTW**: the git
  repository of FFTW does not contain the FFT codelets, they are generated by its OCaml
  program `genfft` (`script/fftw_generate_codelets.py`). opam installs its own internal
  Cygwin, a separate MSYS2 or Cygwin installation is not required. Open a new terminal
  after the winget installation, so that `opam` is found:

      winget install -e --id OCaml.opam
      opam init -y --cygwin-internal-install --no-setup
      opam install -y ocamlbuild ocamlfind num

  Not required if FFTW is disabled (`-DEXTERNAL_WITH_FFTW=OFF`).

* **QtWebEngine** additionally requires flex, bison, gperf, 64-bit Node.js 20 or newer,
  and the Python package `html5lib`. Without them, QtWebEngine's configure step only
  builds QtPdf, and itom does not find Qt's `WebEngineWidgets`.

Optionally, Visual Studio Code as editor:

    winget install -e --id Microsoft.VisualStudioCode

Please be aware that MSYS2 is not required. It's installation may lead to problems in the build process, in particualr if MSYS2 is listed in the system. (see footnote ¹ below).

Long paths: some sources (e.g. Boost tests, Chromium of QtWebEngine) contain paths longer
than 260 characters. All Git checkouts of the externals are therefore cloned with
`core.longpaths=true` (`EXTERNAL_GIT_CONFIG` in `cmake/external_macros.cmake`), so neither
a global Git setting nor the Windows `LongPathsEnabled` setting is required for the checkout.

#### Configure ####

    cmake -S itomProject -B itomProject/build -G "Visual Studio 18 2026" -A x64 ^
          -DENABLE_ITOM_EXTERNAL=ON -DBUILD_ITOM_EXTERNAL=ON
    cmake --build itomProject/build --config Release --parallel 1

#### Build systems and compilers ####

All externals are compiled with MSVC (toolset v145). They are driven by different build
systems:

| External              | Build driver                      | Generator / build tool       | Compiler         |
| --------------------- | ----------------------------------| ---------------------------- | -----------------|
| Qt                    | `configure.bat` → CMake ¹         | Ninja (VS bundle)            | MSVC             |
| QtWebEngine           | `qt-configure-module.bat`         |                              |                  |
|                       | → CMake + Chromium's GN ¹         | Ninja (VS bundle)            | MSVC             |
| VTK                   | CMake (Release + Debug)           | VS2026 / MSBuild             | MSVC             |
| PCL                   | CMake (Release + Debug)           | VS2026 / MSBuild             | MSVC             |
| OpenCV                | CMake                             | VS2026 / MSBuild             | MSVC             |
| FLANN                 | CMake (lz4 from vcpkg ³)          | VS2026 / MSBuild             | MSVC             |
| GLEW                  | CMake                             | VS2026 / MSBuild             | MSVC             |
| qhull                 | CMake                             | VS2026 / MSBuild             | MSVC             |
| FFTW                  | CMake (double + single precision) | VS2026 / MSBuild             | MSVC             |
| libusb                | CMake                             | VS2026 / MSBuild             | MSVC             |
| libptp2               | CMake (Release + Debug)           | VS2026 / MSBuild             | MSVC             |
| Eigen                 | CMake (header only)               | VS2026 / MSBuild             | –                |
| Boost                 | `bootstrap.bat` + b2 (Rel. + Deb.)| b2                           | MSVC ²           |
| Python                | `PCbuild\build.bat` ¹             | MSBuild                      | MSVC ²           |
| vcpkg packages ³      | `vcpkg install` ¹                 | CMake + Ninja (VS bundled)   | MSVC             |
| GenICam ⁴             | prebuilt binaries, only extracted | –                            | prebuilt (VC142) |

¹ Runs inside the Visual Studio x64 developer environment (`vcvars64.bat`), with the CMake
and Ninja bundled with Visual Studio first on `PATH`. If MSYS2 is on `PATH`, its `cmake.exe`,
`ninja.exe` and `gcc` would otherwise be picked up, and MSVC cannot use what they produce.

² The toolset is taken from the compiler used for the build (`MSVC_TOOLSET_VERSION`), so no
Visual Studio version is hardcoded.

³ vcpkg only provides the prebuilt MSVC library lz4 for FLANN (and pkgconf to find it). It
is only run if FLANN has to be built. FLANN's install contains `lz4.h`, `lz4hc.h` and
`lz4.dll`, so it is self-contained for PCL and itom.

⁴ The GenICam source code is only available to EMVA GenICam members, so the binary
packages of the EMVA GenICam package are used (Windows: `Win64_x64`, built with VC142,
binary compatible with newer MSVC versions).


### Building on Ubuntu ###

Tested on Ubuntu 26.04 with CMake 4.2 and GCC 15.

#### Quick start ####

The script `script/build_externals_ubuntu.sh` checks the required packages, configures
itomProject with the external superbuild, builds all missing externals and verifies the
result:

    cd itomProject
    external/script/build_externals_ubuntu.sh --install-deps

Default build directory is `build` inside the itomProject sources (`itomProject/build`, ignored by git;
the default build directory of the CMake extension of VS Code if itomProject is opened as folder).
Important options (see `--help` for all):

| Option              | Meaning                                                                                         |
| ------------------- | ----------------------------------------------------------------------------------------------- |
| `-b, --build DIR`   | build directory                                                                                 |
| `-j, --jobs N`      | maximum parallel jobs of every external build (default: number of cores), see [Memory](#memory) |
| `--install-deps`    | install missing packages with `sudo apt install`                                                |
| `--check-deps`      | only check the required packages                                                                |

Run the script and the build as normal user, not with `sudo`; otherwise the build
directory belongs to root.

#### Required packages ####

    # build tools
    sudo apt install -y build-essential cmake git python3 meson ninja-build pkg-config nasm flex bison

    # FLANN, libusb
    sudo apt install -y liblz4-dev libudev-dev

    # only for FFmpeg under the GPL with x264 and x265 (-DEXTERNAL_FFMPEG_GPL=ON)
    sudo apt install -y libx264-dev libx265-dev libnuma-dev

    # Python, Boost
    sudo apt install -y zlib1g-dev libssl-dev libffi-dev libbz2-dev liblzma-dev libzstd-dev \
        libsqlite3-dev libreadline-dev uuid-dev

    # Qt (qtbase with xcb platform and OpenGL), VTK, PCL
    sudo apt install -y libglib2.0-dev libfontconfig1-dev libfreetype-dev libdbus-1-dev \
        libx11-dev libx11-xcb-dev libxext-dev libxfixes-dev libxi-dev libxrender-dev libxt-dev \
        libxcb1-dev libxcb-cursor-dev libxcb-glx0-dev libxcb-keysyms1-dev libxcb-image0-dev \
        libxcb-shm0-dev libxcb-icccm4-dev libxcb-sync-dev libxcb-xfixes0-dev libxcb-shape0-dev \
        libxcb-randr0-dev libxcb-render-util0-dev libxcb-util-dev libxcb-xinerama0-dev \
        libxcb-xkb-dev libxkbcommon-dev libxkbcommon-x11-dev \
        libgl1-mesa-dev libegl1-mesa-dev libglu1-mesa-dev libdrm-dev libgbm-dev

    # QtWebEngine (always built)
    sudo apt install -y gperf nodejs python3-html5lib libnss3-dev libxshmfence-dev libxkbfile-dev \
        libxcomposite-dev libxdamage-dev libxrandr-dev libxtst-dev libxss-dev libasound2-dev \
        libpulse-dev libcups2-dev libpci-dev libxcb-dri3-dev libxcursor-dev

    # FFTW (generation of the codelets with OCaml), optional: without these packages,
    # OCaml is built from source
    sudo apt install -y ocaml-nox ocamlbuild ocaml-findlib libnum-ocaml-dev

The same list is used by `script/build_externals_ubuntu.sh`; keep both in sync.

#### FFmpeg and GStreamer ####

On Linux, FFmpeg and GStreamer are the video I/O backends of OpenCV: FFmpeg for reading
and writing video files and streams, GStreamer for GStreamer pipelines (e.g. network
streams and V4L2 cameras). Both are found by OpenCV via pkg-config.

* FFmpeg is built from source under the LGPL and only as shared libraries, since the
  externals are distributed (archives of `EXTERNAL_EXPORT`, packages that bundle OpenCV).
  OpenCV can read H.264/H.265 videos, but not write them. `-DEXTERNAL_FFMPEG_GPL=ON`
  builds it under the GPL with the encoders x264 and x265 (packages `libx264-dev`,
  `libx265-dev`, `libnuma-dev`); this is ignored with `EXTERNAL_EXPORT`. FFmpeg is never
  built with `--enable-nonfree`, which would make it non-redistributable. An installed
  FFmpeg with another license (e.g. of an older build) is built again; OpenCV is kept.
* GStreamer is built from source with meson as minimal build for OpenCV (core,
  gst-plugins-base and some gst-plugins-good plugins), without optional third party
  libraries. Alternatively, the distribution packages are used if they are installed
  (`sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev`).
  GStreamer can be disabled with `-DEXTERNAL_WITH_GSTREAMER=OFF`.
* GLib (needed by GStreamer) is taken from the system (`libglib2.0-dev`); it is only
  built from source if it is missing.


#### Prebuilt externals on Ubuntu ####

The archive `itom-3rdParty-<tag>-Ubuntu2604.tar.xz` is created like on Windows and macOS
(see [Export](#export)), in Release and with a separate build directory and install root,
so that it does not contain externals of a Debug build:

    cd itomProject
    external/script/build_externals_ubuntu.sh -b build_release -t Release \
        -DEXTERNAL_EXPORT=ON -DEXTERNAL_DOWNLOAD_PREBUILT=OFF \
        -DEXTERNAL_INSTALL_ROOT=$PWD/build_release/3rdParty
    cmake --build build_release --target external_export

The archive and its `.sha256` file (in `build_release/3rdParty`) are uploaded as assets of
the GitHub release `<tag>` (`v5.0.0-dev`: about 430 MB, XZ packing takes about 15
minutes). The build log of `external_export` lists the Ubuntu packages of the system
libraries that the externals need at runtime. They are part of the
[required packages](#required-packages) (as dependencies of the `-dev` packages), which are
also needed to build itom with the downloaded externals.

### Building on macOS ###

Adapted on macOS 27 (arm64) with CMake 4.5, Apple Clang 21 and Xcode 27. The detailed
description is part of the itom documentation
(`itom/docs/userDoc/source/02_installation/build_osx.rst`).

The externals are built as **universal binaries** for Apple Silicon and Intel Macs
(`EXTERNAL_OSX_ARCHITECTURES`, default `arm64;x86_64`) with the minimum macOS version
`CMAKE_OSX_DEPLOYMENT_TARGET` (default of itomProject: 14.4, the minimum of Qt 6.12).
The platform name is `macOS<deployment target major version><arch>`, e.g.
`macOS14universal` (or `macOS14arm64` with `-DEXTERNAL_OSX_ARCHITECTURES=arm64`).

#### Requirements ####

* **Xcode** with the **Metal Toolchain** for QtWebEngine: its configure step checks for
  Apple's Metal compiler (`xcrun metal`), which is not part of the Command Line Tools:

      sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
      sudo xcodebuild -license accept
      xcodebuild -downloadComponent MetalToolchain

* **Rosetta 2** on Apple Silicon: the x86_64 builds run their configure checks as Intel
  programs:

      softwareupdate --install-rosetta --agree-to-license

* Build tools from [Homebrew](https://brew.sh) (no libraries of Homebrew are used, see
  below):

      # build tools
      brew install cmake git ninja meson nasm pkgconf
      # QtWebEngine
      brew install gperf bison flex node
      # FFTW (generation of the codelets with OCaml), optional: without these packages,
      # OCaml is built from source (for the architecture of this Mac only)
      brew install ocaml ocamlbuild ocaml-findlib ocaml-num

#### Configure ####

    cmake -S itomProject -B itomProject/build -DCMAKE_BUILD_TYPE=Release
    cmake --build itomProject/build --parallel 1

#### macOS specific behaviour ####

* **No libraries of Homebrew or MacPorts**: they exist for one architecture only, are
  built for the running macOS and are missing on the computers that download the
  externals. `/opt/homebrew`, `/usr/local` and `/opt/local` are ignored by all CMake
  projects (`CMAKE_IGNORE_PREFIX_PATH`) and pkg-config only finds the `.pc` files of the
  externals (`PKG_CONFIG_LIBDIR`). Instead:
  * lz4 (FLANN), xz (Python's `lzma`) and OpenSSL (Python's `ssl`, `hashlib`) are built as
    additional externals (macOS only),
  * GLib builds PCRE2 from its subproject, Python uses its bundled libmpdec, Qt, OpenCV and
    PCL their bundled copies of libpng, libjpeg, ... (or are built without them).
* **Universal builds**:
  * Qt/QtWebEngine, Python (`--enable-universalsdk --with-universal-archs=universal2`),
    Boost, GLib, GStreamer, lz4, VTK, PCL and the other CMake externals are built for both
    architectures in one build.
  * FFmpeg, FFTW, OpenCV, OpenSSL and xz select their (SIMD) code per architecture when
    they are configured: they are built for the architecture of the build machine and then
    for the other one (`<build>/<project>-<arch>`, installed into a staging folder), which
    is merged with `lipo` (`script/external_lipo_merge.cmake`; headers that differ, e.g.
    generated configuration headers, are combined with `#if` per architecture).
  * The pip packages of Python are installed for the build machine; the step
    `universal-wheels-<arch>` downloads the wheels of the same versions for the other
    architecture and merges them (`script/external_python_universal.py`). A package whose
    binaries require a newer macOS than the deployment target, or without a wheel of its
    version for the other architecture (e.g. opencv-python 5.1.0.95: macOS 15 only), is
    replaced by the newest older version with wheels for both architectures; a package
    with only a pure Python wheel for the other architecture by that wheel.
* FFmpeg is built under the LGPL (without x264 and x265) and only as shared libraries,
  like on Linux; `EXTERNAL_FFMPEG_GPL` is ignored on macOS.
* Qt: without Xcode (Command Line Tools only), Qt is configured with
  `-DQT_NO_XCODE_MIN_VERSION_CHECK=ON` (otherwise "Can't determine Xcode version");
  only QtWebEngine requires Xcode.
* QtWebEngine: Homebrew's bison and flex (keg-only) are put first on `PATH`; the bison
  2.3 of macOS is too old for Chromium.
* GStreamer is built without the V4L2 plugin (Linux only); GLib is always built.
* FFTW: Homebrew's `ocaml-num` has a META file without the directory of `nums.cmxa`
  (ocamlbuild: "Cannot find file .../num/nums.cmxa"). `script/fftw_generate_codelets.py`
  then writes a corrected copy to `genfft/_findlib` and prepends it to `OCAMLPATH`.
* GenICam: binary package `Mac64_Universal`.
* OpenCV: the pkg-config directory of glib-host is part of its `PKG_CONFIG_PATH`
  (gstreamer-1.0.pc requires glib-2.0).
* FLANN: `lz4.h` and `lz4hc.h` are copied from lz4-host into FLANN's include directory,
  as on Windows.
* PCL is built without OpenMP (not part of Apple Clang) and without `-march=native`; PCL's
  Homebrew libomp fallback is disabled (`USE_HOMEBREW_FALLBACK=OFF`), it sets the flags
  even without libomp.


### Recognition ###

This project is based on [PCL-Superbuild](https://github.com/willperkins/pcl-superbuild)
by Will Perkins (CMake build scripts for cross compiling PCL and its dependencies for
Android and iOS).


### Contribution ###

You are welcome to use and test **itom**. If you want to, you are invited to participate in the development of **itom** or some of its plugins. If you found any bug, feel free to post an issue.


### Contact ###

**itom** is being developed since 2011 by

> [Institut für Technische Optik](http://www.uni-stuttgart.de/ito)

> University of Stuttgart

> Stuttgart

> Germany

in co-operation with
> [twip Optical Solutions GmbH](http://www.twip-os.com)

> Stuttgart

> Germany
