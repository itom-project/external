# itom-external: dependencies of itom v3.1.0 #

This commit documents the versions of the external dependencies of the **itom** release
v3.1.0 (2018-03-05). They are defined in `cmake/external_versions.cmake`.

The release was compiled with Visual Studio 2015 (vc140). The versions apply to the Windows
x64 setup.

| Dependency       | Version | Source | Git tag                                                 |
| ---------------- | ------- | ------ | ------------------------------------------------------- |
| Python           | 3.6.2   | setup  | `v3.6.2` of https://github.com/python/cpython           |
| NumPy            | 1.13.3  | setup  | `v1.13.3` of https://github.com/numpy/numpy             |
| Qt               | 5.9.0   | setup  | `v5.9.0` of https://github.com/qt/qt5                   |
| QScintilla       | 2.10    | kit    | –                                                       |
| OpenCV           | 3.2.0   | setup  | `3.2.0` of https://github.com/opencv/opencv             |
| Boost            | 1.64.0  | setup  | `boost-1.64.0` of https://github.com/boostorg/boost     |
| Eigen            | 3.2.10  | kit    | `3.2.10` of https://gitlab.com/libeigen/eigen           |
| FLANN            | 1.9.1   | kit    | `1.9.1` of https://github.com/flann-lib/flann           |
| Qhull            | 7.2.0   | kit    | `2015.2` of https://github.com/qhull/qhull              |
| VTK              | 7.1.1   | setup  | `v7.1.1` of https://gitlab.kitware.com/vtk/vtk          |
| PCL              | 1.8.0   | setup  | `pcl-1.8.0` of https://github.com/PointCloudLibrary/pcl |
| FFTW (double)    | 3.3.5   | setup  | `fftw-3.3.5` of https://github.com/FFTW/fftw3           |
| GenApi (GenICam) | 3.0.2   | setup  | –                                                       |
| OpenSSL          | 1.0.2n  | setup  | `OpenSSL_1_0_2n` of https://github.com/openssl/openssl  |

Source of the version:

* setup: read from the files of the released setup of itom v3.1.0
* kit: taken from `itom_development_VS2015_Qt5.9.0_x64`, which was used to compile the release

This commit does not contain a superbuild: the CMake files of the current externals
support neither these versions nor the compiler used at that time.
