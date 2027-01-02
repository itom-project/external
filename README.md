# itom-external: dependencies of itom v3.2.0 #

This commit documents the versions of the external dependencies of the **itom** release
v3.2.0 (2019-05-28). They are defined in `cmake/external_versions.cmake`.

The release was compiled with Visual Studio 2015 (vc140). The versions apply to the Windows
x64 setup.

| Dependency       | Version | Source | Git tag                                                 |
| ---------------- | ------- | ------ | ------------------------------------------------------- |
| Python           | 3.7.2   | setup  | `v3.7.2` of https://github.com/python/cpython           |
| NumPy            | 1.16.2  | setup  | `v1.16.2` of https://github.com/numpy/numpy             |
| Qt               | 5.10.1  | setup  | `v5.10.1` of https://github.com/qt/qt5                  |
| OpenCV           | 3.4.5   | setup  | `3.4.5` of https://github.com/opencv/opencv             |
| Boost            | 1.69.0  | setup  | `boost-1.69.0` of https://github.com/boostorg/boost     |
| Eigen            | 3.3.7   | kit    | `3.3.7` of https://gitlab.com/libeigen/eigen            |
| FLANN            | 1.9.1   | kit    | `1.9.1` of https://github.com/flann-lib/flann           |
| Qhull            | 7.2.0   | kit    | `2015.2` of https://github.com/qhull/qhull              |
| VTK              | 8.2.0   | setup  | `v8.2.0` of https://gitlab.kitware.com/vtk/vtk          |
| PCL              | 1.9.1   | setup  | `pcl-1.9.1` of https://github.com/PointCloudLibrary/pcl |
| FFTW (double)    | 3.3.7   | setup  | `fftw-3.3.7` of https://github.com/FFTW/fftw3           |
| FFTW (single)    | 3.3.5   | setup  | `fftw-3.3.5` of https://github.com/FFTW/fftw3           |
| GenApi (GenICam) | 3.1.0   | setup  | –                                                       |
| OpenSSL          | 1.0.2n  | setup  | `OpenSSL_1_0_2n` of https://github.com/openssl/openssl  |

Source of the version:

* setup: read from the files of the released setup of itom v3.2.0
* kit: taken from `itom_development_VS2015_Qt5.10.1_x64`, which was used to compile the release

This commit does not contain a superbuild: the CMake files of the current externals
support neither these versions nor the compiler used at that time.
