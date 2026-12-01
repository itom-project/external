# itom-external project #

welcome to the open source software **itom**. It allows operating measurement systems with multiple hardware components, like cameras, AD-converters, actuators, motor stages as well as handling your lab automation. The graphical user interface provides a quick and easy access to all components, complex measurement tasks and algorithms can be scripted using the embedded python scripting language and self-defined user interfaces finally provide a possibility to adapt **itom** to your special needs. External hardware or algorithms are added to **itom** by an integrated plugin system.

In order to learn more about **itom**, see the official homepage [itom.bitbucket.io](http://itom.bitbucket.io) or read the [user documentation](http://itom.bitbucket.io/latest/docs/)

### What is this repository for? ###

This repository is the includes the superbuild instructions to add the external depencies for the **itom-project**,
which are currently comprising:

* FFMpeg
* GStreamer
* OpenCV
* Qt
* Boost
* Eigen
* PCAP
* FLANN
* VTK
* PCL


### How do I get set up? ###

Clone this repositoriy and initialize the submodules and update them:

    git clone git@github.com:itom-project/xternal.git

or use the main project to complete an All-In-Build, comprsing **xternals**, **itom**core, **plugins** and **designerplugins** submodules:

    git clone --recursive --remote git@github.com:itom-project/itom.git
    cd itom
    git submodule foreach --recursive git checkout master

### Building on Ubuntu ###

The externals are built as part of **itomProject** (the umbrella repository containing
this repository as submodule `external`). Tested on Ubuntu 26.04 with CMake 4.2 and GCC 15.

#### Quick start ####

The script `script/build_externals_ubuntu.sh` checks the required packages, configures
itomProject with the external superbuild, builds all missing externals and verifies the
result:

    cd itomProject
    external/script/build_externals_ubuntu.sh --install-deps

Default build directory is `../build/itomProject` (next to the itomProject sources).
Important options (see `--help` for all):

| Option              | Meaning                                                              |
| ------------------- | -------------------------------------------------------------------- |
| `-b, --build DIR`   | build directory                                                      |
| `-j, --jobs N`      | maximum parallel jobs of every external build (default: number of cores), see *Memory* below |
| `--no-helpviewer`   | build Qt without QtWebEngine (much faster, less memory)              |
| `--install-deps`    | install missing packages with `sudo apt install`                     |
| `--check-deps`      | only check the required packages                                     |

#### Required packages ####

    # build tools
    sudo apt install -y build-essential cmake git python3 meson ninja-build pkg-config nasm flex bison

    # FFmpeg, FLANN, libusb
    sudo apt install -y libx264-dev libx265-dev libnuma-dev liblz4-dev libudev-dev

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

    # QtWebEngine (only if BUILD_WITH_HELPVIEWER=ON, the default)
    sudo apt install -y gperf nodejs python3-html5lib libnss3-dev libxshmfence-dev libxkbfile-dev \
        libxcomposite-dev libxdamage-dev libxrandr-dev libxtst-dev libxss-dev libasound2-dev \
        libpulse-dev libcups2-dev libpci-dev libxcb-dri3-dev libxcursor-dev

The same list is used by `script/build_externals_ubuntu.sh`; keep both in sync.

GStreamer is built from source with meson as minimal build for OpenCV (core,
gst-plugins-base and some gst-plugins-good plugins), without optional third party
libraries. Alternatively, the distribution packages are used if they are installed
(`sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev`).

Run the script and the build as normal user, not with `sudo`; otherwise the build
directory belongs to root.

#### Manual build ####

    cmake -S itomProject -B build/itomProject -DBUILD_QTVERSION=Qt6 \
          -DENABLE_ITOM_EXTERNAL=ON -DBUILD_ITOM_EXTERNAL=ON
    cmake --build build/itomProject --parallel 1
    cmake -S itomProject -B build/itomProject     # externals are found now

Every external project uses `EXTERNAL_PARALLEL_JOBS` jobs itself, therefore the top level
build runs them one after another (`--parallel 1`). As long as an external is missing,
configuring itomProject stops after the external projects; after a successful build, the
second configure run finds them and continues with itom, plugins and designer plugins.

CMake options of the superbuild:

| Option                       | Default         | Meaning                                                 |
| ---------------------------- | --------------- | ------------------------------------------------------- |
| `EXTERNAL_PARALLEL_JOBS`     | number of cores | maximum parallel jobs of every external build (also Qt / QtWebEngine) |
| `BUILD_WITH_HELPVIEWER`      | `ON`            | build Qt with QtWebEngine (help viewer, plotlyPlot)     |
| `EXTERNAL_WITH_GSTREAMER`    | `ON`            | find or build GStreamer and enable it in OpenCV         |
| `EXTERNAL_UPDATE_DISCONNECTED` | `ON`         | do not git-update the checkouts on every build; set `OFF` once after changing a version |
| `EXTERNAL_FORCE_BUILD`       | `OFF`           | build and install every external again on each build (only for development of the externals) |
| `EXTERNAL_REGISTER_LD_PATHS` | `OFF`           | register the library directories in `/etc/ld.so.conf.d` (calls sudo) |

#### Memory ####

QtWebEngine (Chromium) needs about 2-4 GB RAM per compile job. On machines with little
memory limit the number of jobs, e.g. to *RAM in GB / 4*: `--jobs 4` or
`-DEXTERNAL_PARALLEL_JOBS=4`. If the build was killed, re-run the build command; finished
steps are not repeated. `-UEXTERNAL_PARALLEL_JOBS` returns to the number of cores.

#### Library path ####

The externals are installed to `<build>/external/Install/<name>-host`. Before running itom,
add their library directories to the library path:

    source <build>/external/itom_external_env.sh

### Recognition ###
This project is based on [Superbuild](https://github.com/willperkins/pcl-superbuild) **PCL-Superbuild** by Will Perkins.


### Contribution ###

You are welcome to use and test **itom**. If you want to you are invited to participate in the development of **itom** or some of its plugins. If you found any bug, feel free to post an issue.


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


CMake build scripts for cross compiling PCL and its dependencies for Android and iOS.    