# itom-external: dependencies of itom v4.3.0 #

This commit documents the versions of the external dependencies of the **itom** release
v4.3.0 (2024-11-09). They are defined in `cmake/external_versions.cmake`.

The release was compiled with Visual Studio 2019 (vc142). The versions apply to the Windows
x64 setup.

| Dependency       | Version | Source | Git tag                                                  |
| ---------------- | ------- | ------ | -------------------------------------------------------- |
| Python           | 3.12.4  | setup  | `v3.12.4` of https://github.com/python/cpython           |
| NumPy            | 1.26.4  | setup  | `v1.26.4` of https://github.com/numpy/numpy              |
| Qt               | 5.15.2  | setup  | `v5.15.2` of https://github.com/qt/qt5                   |
| OpenCV           | 4.10.0  | setup  | `4.10.0` of https://github.com/opencv/opencv             |
| Boost            | 1.77.0  | kit    | `boost-1.77.0` of https://github.com/boostorg/boost      |
| Eigen            | 3.4.0   | kit    | `3.4.0` of https://gitlab.com/libeigen/eigen             |
| FLANN            | 1.9.1   | kit    | `1.9.1` of https://github.com/flann-lib/flann            |
| Qhull            | 8.0.2   | kit    | `2020.2` of https://github.com/qhull/qhull               |
| VTK              | 9.0.3   | kit    | `v9.0.3` of https://gitlab.kitware.com/vtk/vtk           |
| PCL              | 1.12.0  | setup  | `pcl-1.12.0` of https://github.com/PointCloudLibrary/pcl |
| FFTW (double)    | 3.3.5   | setup  | `fftw-3.3.5` of https://github.com/FFTW/fftw3            |
| GenApi (GenICam) | 3.4     | setup  | –                                                        |
| libusb           | 1.0.27  | setup  | `v1.0.27-0` of https://github.com/libusb/libusb-cmake    |

Source of the version:

* setup: read from the files of the released setup of itom v4.3.0
* kit: taken from `itom_development_VS2019_Qt5.15.2_x64`, which was used to compile the release

This commit does not contain a superbuild: the CMake files of the current externals
support neither these versions nor the compiler used at that time.
