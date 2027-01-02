# Fixes of the CMake build of FFTW 3.3.11 (patch step of fftw-fetch, idempotent):
#
# CMakeLists.txt sets the compiler flags of the AVX2 codelets (dft/simd/avx2*,
# rdft/simd/avx2*) with set_source_files_properties(... COMPILE_FLAGS "${AVX2_FLAG}") and
# afterwards with COMPILE_FLAGS "${FMA_FLAG}", which replaces the first one. With GCC and
# Clang (-mavx2, -mfma) the codelets are then compiled without -mavx2 and fail with
# '#error "compiling simd-avx2-128.h without avx2 support"'. MSVC is not affected (no FMA
# flag). Both flags are set together now. A global -mavx2 is no option: FFTW selects the
# SIMD codelets at runtime, the other files must run on processors without AVX2.
#
# Usage: cmake -DSOURCE_DIR=<fftw source dir> -P fftw-fixes.cmake

if(NOT SOURCE_DIR OR NOT EXISTS "${SOURCE_DIR}/CMakeLists.txt")
  message(FATAL_ERROR "fftw-fixes: SOURCE_DIR ('${SOURCE_DIR}') must be the FFTW source directory.")
endif()
set(_file "${SOURCE_DIR}/CMakeLists.txt")
file(READ "${_file}" _content)
set(_old "PROPERTIES COMPILE_FLAGS \"\${FMA_FLAG}\")")
set(_new "PROPERTIES COMPILE_FLAGS \"\${AVX2_FLAG} \${FMA_FLAG}\")")
string(FIND "${_content}" "${_old}" _pos)
if(_pos EQUAL -1)
  string(FIND "${_content}" "${_new}" _pos)
  if(_pos EQUAL -1)
    message(WARNING "fftw-fixes: the FMA flags were not found in ${_file}, not patched.")
  else()
    message(STATUS "fftw-fixes: ${_file} is already patched")
  endif()
  return()
endif()
string(REPLACE "${_old}" "${_new}" _content "${_content}")
file(WRITE "${_file}" "${_content}")
message(STATUS "fftw-fixes: AVX2 and FMA flags of the AVX2 codelets set together in ${_file}")
