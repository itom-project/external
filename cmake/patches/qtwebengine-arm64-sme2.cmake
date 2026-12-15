# Turns off SME2 in the ffmpeg of QtWebEngine (Chromium) for Linux arm64 if the
# assembler of the C compiler does not know it (GNU as < 2.40, e.g. Ubuntu 22.04 with
# binutils 2.38, the base of NVIDIA JetPack 6).
#
# Chromium does not run the configure script of ffmpeg, it uses pre-generated
# configurations (third_party/ffmpeg/chromium/config/<branding>/linux/arm64/config.h),
# created with a current clang. They set HAVE_AS_ARCHEXT_SME_I16I64_DIRECTIVE and
# HAVE_AS_ARCHEXT_SME2_DIRECTIVE to 1, therefore libavutil/aarch64/asm.S emits
# ".arch_extension nosme-i16i64" and ".arch_extension nosme2" in every assembler file.
# Older GNU assemblers stop with "unknown architectural extension `sme2'".
#
# The fix sets these directives and HAVE_SME_I16I64 / HAVE_SME2 to 0. Chromium's ffmpeg
# contains no SME2 or SME-I16I64 code (only cpu_sme.S, which uses plain SME and is kept),
# so nothing is lost. With a current assembler (Ubuntu 24.04, Debian 13) nothing is
# changed.
#
# Checked with Qt 6.12.0 / QtWebEngine 6.140.0. external-macro-qt.cmake prints a
# reminder if other versions are configured: then check if the fix is still needed
# and if the replaced lines still exist, and update the versions there.
#
# Usage: cmake -DQTWEBENGINE_SOURCE_DIR=<qtwebengine sources> -DC_COMPILER=<C compiler>
#              -DWORK_DIR=<folder for temporary files> -P <this file>
#
# The script is idempotent: lines that are already changed are skipped.

foreach(_var QTWEBENGINE_SOURCE_DIR C_COMPILER WORK_DIR)
  if(NOT ${_var})
    message(FATAL_ERROR "qtwebengine-arm64-sme2.cmake: ${_var} is not set.")
  endif()
endforeach()

# 1. does the assembler know the extensions?
file(MAKE_DIRECTORY "${WORK_DIR}")
set(_test_src "${WORK_DIR}/sme2_test.S")
set(_test_obj "${WORK_DIR}/sme2_test.o")
file(WRITE "${_test_src}" ".arch_extension sme-i16i64\n.arch_extension sme2\n")
execute_process(
  COMMAND "${C_COMPILER}" -c "${_test_src}" -o "${_test_obj}"
  RESULT_VARIABLE _result
  OUTPUT_QUIET
  ERROR_VARIABLE _error)
file(REMOVE "${_test_src}" "${_test_obj}")
if(_result EQUAL 0)
  message(STATUS "QtWebEngine arm64 SME2 fix: not needed, the assembler of ${C_COMPILER} knows SME2.")
  return()
endif()
message(STATUS "QtWebEngine arm64 SME2 fix: the assembler of ${C_COMPILER} does not know SME2, it is turned off in ffmpeg.")

# 2. turn off SME2 and SME-I16I64 in the ffmpeg configurations
set(_config_dir "${QTWEBENGINE_SOURCE_DIR}/src/3rdparty/chromium/third_party/ffmpeg/chromium/config")
set(_found FALSE)
foreach(_branding Chrome Chromium)
  set(_file "${_config_dir}/${_branding}/linux/arm64/config.h")
  if(NOT EXISTS "${_file}")
    continue()
  endif()
  set(_found TRUE)
  file(READ "${_file}" _content)
  set(_changed FALSE)
  foreach(_define HAVE_SME_I16I64 HAVE_SME2 HAVE_AS_ARCHEXT_SME_I16I64_DIRECTIVE HAVE_AS_ARCHEXT_SME2_DIRECTIVE)
    string(REGEX MATCH "#define ${_define} 1" _match "${_content}")
    if(_match)
      string(REPLACE "#define ${_define} 1" "#define ${_define} 0" _content "${_content}")
      set(_changed TRUE)
    endif()
  endforeach()
  if(_changed)
    file(WRITE "${_file}" "${_content}")
    message(STATUS "QtWebEngine arm64 SME2 fix: ${_branding}/linux/arm64/config.h changed.")
  else()
    message(STATUS "QtWebEngine arm64 SME2 fix: ${_branding}/linux/arm64/config.h already changed.")
  endif()
endforeach()
if(NOT _found)
  message(WARNING "QtWebEngine arm64 SME2 fix: no ffmpeg configuration found in ${_config_dir}. "
    "The layout of Chromium has changed, check cmake/patches/qtwebengine-arm64-sme2.cmake.")
endif()
