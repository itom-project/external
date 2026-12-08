# - itom software - 
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2023, Institut fuer Technische Optik (ITO),
# Universitaet Stuttgart, Germany
#
# itom is free software; you can redistribute it and/or modify it
# under the terms of the GNU Library General Public Licence as published by
# the Free Software Foundation; either version 2 of the Licence, or (at
# your option) any later version.
#
# itom is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU Library
# General Public Licence for more details.
#
# You should have received a copy of the GNU Library General Public License
# along with multipoint. If not, see <http://www.gnu.org/licenses/>.

# Resources and Instructions: https://www.tcpdump.org/

#
# PCAP fetch
#
macro(fetch_pcap)
  ExternalProject_Add(
    pcap-fetch
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/pcap
    BINARY_DIR ${EXTERNAL_SOURCE_PREFIX}/pcap
    INSTALL_DIR ${EXTERNAL_SOURCE_PREFIX}/pcap
    GIT_REPOSITORY ${EXTERNAL_REPO_PCAP}
    GIT_TAG libpcap-${EXTERNAL_VERSION_PCAP}
    GIT_SHALLOW TRUE
    GIT_CONFIG ${EXTERNAL_GIT_CONFIG}
    GIT_PROGRESS TRUE
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ${CMAKE_COMMAND} -E echo "Skipping install step."
  )
endmacro()


#
# PCAP compile
#
macro(compile_pcap)
  set(proj pcap-host)
  ExternalProject_Add(
    ${proj}
    INSTALL_DIR ${EXTERNAL_INSTALL_DIR_PCAP}
    STAMP_DIR ${EXTERNAL_STAMP_PREFIX}/${proj}
    TMP_DIR ${EXTERNAL_TMP_PREFIX}/${proj}
    BINARY_DIR ${EXTERNAL_BUILD_PREFIX}/${proj}
    # Ninja: run the steps in the console pool, i.e. one external project at a
    # time, since each project already uses EXTERNAL_PARALLEL_JOBS jobs itself.
    USES_TERMINAL_CONFIGURE 1
    USES_TERMINAL_BUILD 1
    USES_TERMINAL_INSTALL 1
    SOURCE_DIR ${EXTERNAL_SOURCE_PREFIX}/pcap
    DOWNLOAD_COMMAND ""
    DEPENDS pcap-fetch
    CONFIGURE_COMMAND ${EXTERNAL_SOURCE_PREFIX}/pcap/configure
      -prefix ${EXTERNAL_INSTALL_DIR_PCAP}
      #
      #-release
      #-shared
    BUILD_COMMAND make -j${EXTERNAL_PARALLEL_JOBS}
    #INSTALL_COMMAND make install
  )
  external_add_cleanup_step(${proj})
  add_to_env(${EXTERNAL_INSTALL_NAME_PCAP}/lib)
  force_build(${proj})
endmacro()