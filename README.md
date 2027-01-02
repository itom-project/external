# itom-external: dependencies of itom v4.0.0 #

This commit documents the versions of the external dependencies of the **itom** release
v4.0.0 (2020-07-03). They are defined in `cmake/external_versions.cmake`.

The release was compiled with Visual Studio 2017 (vc141). The versions apply to the Windows
x64 setup.

| Dependency       | Version | Source | Git tag                                                  |
| ---------------- | ------- | ------ | -------------------------------------------------------- |
| Python           | 3.8.1   | setup  | `v3.8.1` of https://github.com/python/cpython            |
| NumPy            | 1.18.5  | setup  | `v1.18.5` of https://github.com/numpy/numpy              |
| Qt               | 5.12.6  | setup  | `v5.12.6` of https://github.com/qt/qt5                   |
| OpenCV           | 4.2.0   | setup  | `4.2.0` of https://github.com/opencv/opencv              |
| Boost            | 1.72.0  | setup  | `boost-1.72.0` of https://github.com/boostorg/boost      |
| Eigen            | 3.3.7   | kit    | `3.3.7` of https://gitlab.com/libeigen/eigen             |
| FLANN            | 1.9.1   | kit    | `1.9.1` of https://github.com/flann-lib/flann            |
| Qhull            | 7.3.2   | kit    | `2019.1` of https://github.com/qhull/qhull               |
| VTK              | 8.2.0   | setup  | `v8.2.0` of https://gitlab.kitware.com/vtk/vtk           |
| PCL              | 1.10.0  | setup  | `pcl-1.10.0` of https://github.com/PointCloudLibrary/pcl |
| FFTW (double)    | 3.3.7   | setup  | `fftw-3.3.7` of https://github.com/FFTW/fftw3            |
| FFTW (single)    | 3.3.5   | setup  | `fftw-3.3.5` of https://github.com/FFTW/fftw3            |
| GenApi (GenICam) | 3.2.0   | setup  | –                                                        |

Source of the version:

* setup: read from the files of the released setup of itom v4.0.0
* kit: taken from `itom_development_VS2017_Qt5.12.6_x64`, which was used to compile the release

This commit does not contain a superbuild: the CMake files of the current externals
support neither these versions nor the compiler used at that time.
