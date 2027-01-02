# Runs a step (configure or build) of the Qt / QtWebEngine build with a number of
# parallel jobs that depends on the RAM that is available when the step starts.
#
#   cmake -DMB_PER_JOB=<MB> -DMAX_JOBS=<n> [-DJOBS=<n>] [-DRESERVE_MB=<MB>]
#         -P external_qt_jobs.cmake -- <command> [<arg>...]
#
#   jobs = (available RAM - RESERVE_MB) / MB_PER_JOB, at least 1 and at most MAX_JOBS
#
# JOBS (if not empty) is used instead (EXTERNAL_QT_PARALLEL_JOBS,
# EXTERNAL_QTWEBENGINE_PARALLEL_JOBS). The command is executed with the environment
# variables NINJAFLAGS and NINJAJOBS set to -j<jobs> (QtWebEngine takes the job limit of
# Chromium's internal ninja call from NINJAFLAGS at configure time); every argument
# @JOBS@ of the command is replaced by the number of jobs (e.g. --parallel @JOBS@).

if(NOT MB_PER_JOB OR NOT MAX_JOBS)
  message(FATAL_ERROR "external_qt_jobs.cmake: MB_PER_JOB and MAX_JOBS are required.")
endif()
if(NOT DEFINED RESERVE_MB)
  set(RESERVE_MB 1024)
endif()

# the command: all arguments after "--"
set(_cmd "")
set(_found FALSE)
math(EXPR _last "${CMAKE_ARGC} - 1")
foreach(_i RANGE 1 ${_last})
  set(_arg "${CMAKE_ARGV${_i}}")
  if(_found)
    # keep semicolons inside an argument (e.g. lists of paths)
    string(REPLACE ";" "\\;" _arg "${_arg}")
    list(APPEND _cmd "${_arg}")
  elseif(_arg STREQUAL "--")
    set(_found TRUE)
  endif()
endforeach()
if(NOT _cmd)
  message(FATAL_ERROR "external_qt_jobs.cmake: no command given after '--'.")
endif()

cmake_host_system_information(RESULT _avail QUERY AVAILABLE_PHYSICAL_MEMORY)
cmake_host_system_information(RESULT _total QUERY TOTAL_PHYSICAL_MEMORY)
# macOS: AVAILABLE_PHYSICAL_MEMORY only counts the free pages. macOS keeps most of the
# unused RAM as inactive (file cache) pages, which are released on demand, so the
# result would mostly be 1 job. Count the free, inactive, speculative and purgeable
# pages of vm_stat instead.
if(CMAKE_HOST_APPLE)
  execute_process(COMMAND vm_stat OUTPUT_VARIABLE _vm_stat RESULT_VARIABLE _vm_result
    ERROR_QUIET)
  if(_vm_result EQUAL 0 AND _vm_stat MATCHES "page size of ([0-9]+) bytes")
    set(_page_size ${CMAKE_MATCH_1})
    set(_pages 0)
    foreach(_kind free inactive speculative purgeable)
      if(_vm_stat MATCHES "Pages ${_kind}: *([0-9]+)")
        math(EXPR _pages "${_pages} + ${CMAKE_MATCH_1}")
      endif()
    endforeach()
    math(EXPR _vm_avail "${_pages} / 1024 * ${_page_size} / 1024")
    if(_vm_avail GREATER _avail)
      set(_avail ${_vm_avail})
    endif()
  endif()
endif()
if(JOBS)
  set(_jobs ${JOBS})
  set(_reason "set explicitly")
else()
  math(EXPR _jobs "(${_avail} - ${RESERVE_MB}) / ${MB_PER_JOB}")
  if(_jobs LESS 1)
    set(_jobs 1)
  endif()
  if(_jobs GREATER MAX_JOBS)
    set(_jobs ${MAX_JOBS})
  endif()
  set(_reason "${_avail} of ${_total} MB RAM available, ${MB_PER_JOB} MB per job, at most ${MAX_JOBS}")
endif()
message(STATUS "Parallel jobs: ${_jobs} (${_reason})")

string(REPLACE "@JOBS@" "${_jobs}" _cmd "${_cmd}")
execute_process(
  COMMAND ${CMAKE_COMMAND} -E env NINJAFLAGS=-j${_jobs} NINJAJOBS=-j${_jobs} ${_cmd}
  RESULT_VARIABLE _result
)
if(NOT _result EQUAL 0)
  message(FATAL_ERROR "Command failed (${_result}): ${_cmd}")
endif()
