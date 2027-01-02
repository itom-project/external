# Writes the findlib META file of the OCaml library num (see cmake/macros/external-macro-ocaml.cmake):
# num is installed in the legacy layout (libraries in the standard library directory)
# without ocamlfind, so the sub package num.core gets the directory of the standard
# library ("^"), e.g. for 'ocamlbuild -pkgs num' (genfft of FFTW).
#
# Usage: cmake -DSOURCE_META=<num>/src/META.num -DTARGET_META=<prefix>/lib/ocaml/num/META -P <this file>

if(NOT SOURCE_META OR NOT TARGET_META OR NOT EXISTS "${SOURCE_META}")
  message(FATAL_ERROR "ocaml_num_meta: SOURCE_META ('${SOURCE_META}') and TARGET_META ('${TARGET_META}') are required.")
endif()
file(READ "${SOURCE_META}" _meta)
if(NOT _meta MATCHES "directory")
  string(REPLACE "package \"core\" (" "package \"core\" (\n  directory = \"^\"" _meta "${_meta}")
endif()
get_filename_component(_dir "${TARGET_META}" DIRECTORY)
file(MAKE_DIRECTORY "${_dir}")
file(WRITE "${TARGET_META}" "${_meta}")
message(STATUS "ocaml_num_meta: ${TARGET_META} written")
