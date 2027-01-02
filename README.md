# itom-external: dependencies of itom v3.0.0 #

This commit documents the versions of the external dependencies of the **itom** release
v3.0.0 (2017-04-12). They are defined in `cmake/external_versions.cmake`.

The release was compiled with Visual Studio 2013 (vc120). The versions apply to the Windows
x64 setup.

| Dependency       | Version | Source | Git tag                                                 |
| ---------------- | ------- | ------ | ------------------------------------------------------- |
| Python           | 3.6.1   | setup  | `v3.6.1` of https://github.com/python/cpython           |
| NumPy            | 1.11.3  | setup  | `v1.11.3` of https://github.com/numpy/numpy             |
| Qt               | 5.6.1   | setup  | `v5.6.1-1` of https://github.com/qt/qt5                 |
| QScintilla       | 2.9.1   | kit    | –                                                       |
| OpenCV           | 3.1.0   | setup  | `3.1.0` of https://github.com/opencv/opencv             |
| Boost            | 1.60.0  | setup  | `boost-1.60.0` of https://github.com/boostorg/boost     |
| Eigen            | 3.2.7   | kit    | `3.2.7` of https://gitlab.com/libeigen/eigen            |
| FLANN            | 1.7.1   | kit    | –                                                       |
| Qhull            | 7.2.0   | kit    | `2015.2` of https://github.com/qhull/qhull              |
| VTK              | 7.0.0   | setup  | `v7.0.0` of https://gitlab.kitware.com/vtk/vtk          |
| PCL              | 1.8.0   | kit    | `pcl-1.8.0` of https://github.com/PointCloudLibrary/pcl |
| GLEW             | 1.13.0  | kit    | `glew-1.13.0` of https://github.com/nigels-com/glew     |
| FFTW (double)    | 3.3.5   | setup  | `fftw-3.3.5` of https://github.com/FFTW/fftw3           |
| GenApi (GenICam) | 3.0.1   | setup  | –                                                       |

Source of the version:

* setup: read from the files of the released setup of itom v3.0.0
* kit: taken from `itom_development_VS2013_Qt5.6.1_x64`, which was used to compile the release

This commit does not contain a superbuild: the CMake files of the current externals
support neither these versions nor the compiler used at that time.
