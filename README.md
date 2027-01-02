# itom-external: dependencies of itom v2.0.0 #

This commit documents the versions of the external dependencies of the **itom** release
v2.0.0 (2015-07-22). They are defined in `cmake/external_versions.cmake`.

The release was compiled with Visual Studio 2010 (vc100). The versions apply to the Windows
x64 setup.

| Dependency    | Version | Source | Git tag                                                 |
| ------------- | ------- | ------ | ------------------------------------------------------- |
| Python        | 3.4.2   | setup  | `v3.4.2` of https://github.com/python/cpython           |
| NumPy         | 1.9.2   | setup  | `v1.9.2` of https://github.com/numpy/numpy              |
| Qt            | 5.3.2   | setup  | `v5.3.2` of https://github.com/qt/qt5                   |
| QScintilla    | 2.8     | kit    | –                                                       |
| OpenCV        | 2.4.10  | setup  | `2.4.10` of https://github.com/opencv/opencv            |
| Boost         | 1.57.0  | setup  | `boost-1.57.0` of https://github.com/boostorg/boost     |
| Eigen         | 3.0.5   | kit    | `3.0.5` of https://gitlab.com/libeigen/eigen            |
| FLANN         | 1.7.1   | kit    | –                                                       |
| Qhull         | 6.2.0   | kit    | `2011.1` of https://github.com/qhull/qhull              |
| VTK           | 6.1.0   | setup  | `v6.1.0` of https://gitlab.kitware.com/vtk/vtk          |
| PCL           | 1.8.0   | kit    | `pcl-1.8.0` of https://github.com/PointCloudLibrary/pcl |
| FFTW (double) | 3.3.3   | setup  | `fftw-3.3.3` of https://github.com/FFTW/fftw3           |

Source of the version:

* setup: read from the files of the released setup of itom v2.0.0
* kit: taken from `itom_development_VS2010_x64`, which was used to compile the release

This commit does not contain a superbuild: the CMake files of the current externals
support neither these versions nor the compiler used at that time.
