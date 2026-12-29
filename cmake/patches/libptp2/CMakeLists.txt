# CMake project of libptp2 for the itom externals (see external-macro-libptp2.cmake).
#
# libptp2 only has an autotools build. This file is copied into the checkout of
# https://github.com/emsi/libptp2 by libptp2-fixes.cmake. Only the library is built,
# not the command line tool ptpcam (it needs the old libusb 0.1 API).
#
# libptp2 is licensed under the GNU General Public License, version 2 or later.
cmake_minimum_required(VERSION 3.12...3.29)

project(libptp2 VERSION 1.2.0 LANGUAGES C)

include(CMakePackageConfigHelpers)

# all functions are exported on Windows, without __declspec in the sources
set(CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS ON)

# ptp.c and properties.c include the config.h of autotools. No value of it is needed.
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/generated/config.h" "/* not used in the CMake build */\n")

# ptp-pack.c is included by ptp.c
add_library(libptp2 SHARED src/ptp.c src/properties.c src/ptp.h)
add_library(libptp2::libptp2 ALIAS libptp2)

# libptp2.dll / libptp2.lib (Debug: libptp2d), libptp2.so, libptp2.dylib
set_target_properties(libptp2 PROPERTIES
    OUTPUT_NAME ptp2
    PREFIX lib
    IMPORT_PREFIX lib
    C_STANDARD 11
)
if(WIN32)
    set_target_properties(libptp2 PROPERTIES DEBUG_POSTFIX d)
    target_link_libraries(libptp2 PRIVATE ws2_32)
    target_compile_definitions(libptp2 PRIVATE strncasecmp=_strnicmp _CRT_SECURE_NO_WARNINGS)
endif()

target_include_directories(libptp2
    PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/generated"
    INTERFACE $<INSTALL_INTERFACE:include>
)

install(TARGETS libptp2 EXPORT libptp2Targets
    RUNTIME DESTINATION bin
    LIBRARY DESTINATION lib
    ARCHIVE DESTINATION lib
)
install(FILES src/ptp.h src/libptp-endian.h src/libptp-stdint.h DESTINATION include/libptp2)
install(EXPORT libptp2Targets NAMESPACE libptp2:: DESTINATION lib/cmake/libptp2)

file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/libptp2Config.cmake"
"include(\"\${CMAKE_CURRENT_LIST_DIR}/libptp2Targets.cmake\")
# never use the Debug library (Debug C runtime) for the optimized configurations
set_target_properties(libptp2::libptp2 PROPERTIES
    MAP_IMPORTED_CONFIG_RELWITHDEBINFO \"RelWithDebInfo;Release\"
    MAP_IMPORTED_CONFIG_MINSIZEREL \"MinSizeRel;Release\"
)
")
write_basic_package_version_file("${CMAKE_CURRENT_BINARY_DIR}/libptp2ConfigVersion.cmake"
    COMPATIBILITY SameMajorVersion)
install(FILES
    "${CMAKE_CURRENT_BINARY_DIR}/libptp2Config.cmake"
    "${CMAKE_CURRENT_BINARY_DIR}/libptp2ConfigVersion.cmake"
    DESTINATION lib/cmake/libptp2)
