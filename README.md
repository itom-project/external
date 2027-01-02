# itom-external: dependencies of itom v1.1.0 #

This commit documents the versions of the external dependencies of the **itom** release
v1.1.0 (2014-01-27). They are defined in `cmake/external_versions.cmake`.

The release was compiled with Visual Studio 2010 (vc100). The versions apply to the Windows
x64 setup.

| Dependency | Version  | Source | Git tag                                                 |
| ---------- | -------- | ------ | ------------------------------------------------------- |
| Python     | 3.3.0    | setup  | `v3.3.0` of https://github.com/python/cpython           |
| NumPy      | 1.7.1rc1 | setup  | `v1.7.1rc1` of https://github.com/numpy/numpy           |
| Qt         | 4.8.2    | setup  | `v4.8.2` of https://github.com/qt/qt                    |
| OpenCV     | 2.4.6    | setup  | `2.4.6` of https://github.com/opencv/opencv             |
| Boost      | 1.49.0   | kit    | `boost-1.49.0` of https://github.com/boostorg/boost     |
| Eigen      | 3.0.3    | kit    | `3.0.3` of https://gitlab.com/libeigen/eigen            |
| FLANN      | 1.7.1    | kit    | –                                                       |
| Qhull      | 6.2.0    | kit    | `2011.1` of https://github.com/qhull/qhull              |
| VTK        | 5.8.0    | kit    | `v5.8.0` of https://gitlab.kitware.com/vtk/vtk          |
| PCL        | 1.6.0    | setup  | `pcl-1.6.0` of https://github.com/PointCloudLibrary/pcl |
| GLEW       | 1.9.0    | setup  | `glew-1.9.0` of https://github.com/nigels-com/glew      |

Source of the version:

* setup: read from the files of the released setup of itom v1.1.0
* kit: taken from `PCL-1.6.0-AllInOne-msvc2010-win64`, which was used to compile the release

This commit does not contain a superbuild: the CMake files of the current externals
support neither these versions nor the compiler used at that time.
