# itom-external: dependencies of itom v1.0.11 #

This commit documents the versions of the external dependencies of the **itom** release
v1.0.11 (2013-05-22). They are defined in `cmake/external_versions.cmake`.

The release was compiled with Visual Studio 2010 (vc100). The versions apply to the Windows
x64 setup.

| Dependency | Version  | Source | Git tag                                       |
| ---------- | -------- | ------ | --------------------------------------------- |
| Python     | 3.3.0    | setup  | `v3.3.0` of https://github.com/python/cpython |
| NumPy      | 1.7.1rc1 | setup  | `v1.7.1rc1` of https://github.com/numpy/numpy |
| Qt         | 4.8.2    | setup  | `v4.8.2` of https://github.com/qt/qt          |
| OpenCV     | 2.3.0    | setup  | `2.3.0` of https://github.com/opencv/opencv   |

Source of the version:

* setup: read from the files of the released setup of itom v1.0.11

This commit does not contain a superbuild: the CMake files of the current externals
support neither these versions nor the compiler used at that time.
