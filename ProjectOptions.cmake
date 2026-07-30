include(cmake/LibFuzzer.cmake)
include(CMakeDependentOption)
include(CheckCXXCompilerFlag)


include(CheckCXXSourceCompiles)


macro(sysarchPlayground_supports_sanitizers)
  # Emscripten doesn't support sanitizers
  if(EMSCRIPTEN)
    set(SUPPORTS_UBSAN OFF)
    set(SUPPORTS_ASAN OFF)
  elseif((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND NOT WIN32)

    message(STATUS "Sanity checking UndefinedBehaviorSanitizer, it should be supported on this platform")
    set(TEST_PROGRAM "int main() { return 0; }")

    # Check if UndefinedBehaviorSanitizer works at link time
    set(CMAKE_REQUIRED_FLAGS "-fsanitize=undefined")
    set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=undefined")
    check_cxx_source_compiles("${TEST_PROGRAM}" HAS_UBSAN_LINK_SUPPORT)

    if(HAS_UBSAN_LINK_SUPPORT)
      message(STATUS "UndefinedBehaviorSanitizer is supported at both compile and link time.")
      set(SUPPORTS_UBSAN ON)
    else()
      message(WARNING "UndefinedBehaviorSanitizer is NOT supported at link time.")
      set(SUPPORTS_UBSAN OFF)
    endif()
  else()
    set(SUPPORTS_UBSAN OFF)
  endif()

  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND WIN32)
    set(SUPPORTS_ASAN OFF)
  else()
    if (NOT WIN32)
      message(STATUS "Sanity checking AddressSanitizer, it should be supported on this platform")
      set(TEST_PROGRAM "int main() { return 0; }")

      # Check if AddressSanitizer works at link time
      set(CMAKE_REQUIRED_FLAGS "-fsanitize=address")
      set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=address")
      check_cxx_source_compiles("${TEST_PROGRAM}" HAS_ASAN_LINK_SUPPORT)

      if(HAS_ASAN_LINK_SUPPORT)
        message(STATUS "AddressSanitizer is supported at both compile and link time.")
        set(SUPPORTS_ASAN ON)
      else()
        message(WARNING "AddressSanitizer is NOT supported at link time.")
        set(SUPPORTS_ASAN OFF)
      endif()
    else()
      set(SUPPORTS_ASAN ON)
    endif()
  endif()
endmacro()

macro(sysarchPlayground_setup_options)
  option(sysarchPlayground_ENABLE_HARDENING "Enable hardening" ON)
  option(sysarchPlayground_ENABLE_COVERAGE "Enable coverage reporting" OFF)
  cmake_dependent_option(
    sysarchPlayground_ENABLE_GLOBAL_HARDENING
    "Attempt to push hardening options to built dependencies"
    ON
    sysarchPlayground_ENABLE_HARDENING
    OFF)

  sysarchPlayground_supports_sanitizers()

  if(NOT PROJECT_IS_TOP_LEVEL OR sysarchPlayground_PACKAGING_MAINTAINER_MODE)
    option(sysarchPlayground_ENABLE_IPO "Enable IPO/LTO" OFF)
    option(sysarchPlayground_WARNINGS_AS_ERRORS "Treat Warnings As Errors" OFF)
    option(sysarchPlayground_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" OFF)
    option(sysarchPlayground_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(sysarchPlayground_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" OFF)
    option(sysarchPlayground_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(sysarchPlayground_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(sysarchPlayground_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(sysarchPlayground_ENABLE_CLANG_TIDY "Enable clang-tidy" OFF)
    option(sysarchPlayground_ENABLE_CPPCHECK "Enable cpp-check analysis" OFF)
    option(sysarchPlayground_ENABLE_PCH "Enable precompiled headers" OFF)
    option(sysarchPlayground_ENABLE_CACHE "Enable ccache" OFF)
  else()
    option(sysarchPlayground_ENABLE_IPO "Enable IPO/LTO" ON)
    option(sysarchPlayground_WARNINGS_AS_ERRORS "Treat Warnings As Errors" ON)
    option(sysarchPlayground_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" ${SUPPORTS_ASAN})
    option(sysarchPlayground_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(sysarchPlayground_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" ${SUPPORTS_UBSAN})
    option(sysarchPlayground_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(sysarchPlayground_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(sysarchPlayground_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(sysarchPlayground_ENABLE_CLANG_TIDY "Enable clang-tidy" ON)
    option(sysarchPlayground_ENABLE_CPPCHECK "Enable cpp-check analysis" ON)
    option(sysarchPlayground_ENABLE_PCH "Enable precompiled headers" OFF)
    option(sysarchPlayground_ENABLE_CACHE "Enable ccache" ON)
  endif()

  if(NOT PROJECT_IS_TOP_LEVEL)
    mark_as_advanced(
      sysarchPlayground_ENABLE_IPO
      sysarchPlayground_WARNINGS_AS_ERRORS
      sysarchPlayground_ENABLE_SANITIZER_ADDRESS
      sysarchPlayground_ENABLE_SANITIZER_LEAK
      sysarchPlayground_ENABLE_SANITIZER_UNDEFINED
      sysarchPlayground_ENABLE_SANITIZER_THREAD
      sysarchPlayground_ENABLE_SANITIZER_MEMORY
      sysarchPlayground_ENABLE_UNITY_BUILD
      sysarchPlayground_ENABLE_CLANG_TIDY
      sysarchPlayground_ENABLE_CPPCHECK
      sysarchPlayground_ENABLE_COVERAGE
      sysarchPlayground_ENABLE_PCH
      sysarchPlayground_ENABLE_CACHE)
  endif()

  sysarchPlayground_check_libfuzzer_support(LIBFUZZER_SUPPORTED)
  if(LIBFUZZER_SUPPORTED AND (sysarchPlayground_ENABLE_SANITIZER_ADDRESS OR sysarchPlayground_ENABLE_SANITIZER_THREAD OR sysarchPlayground_ENABLE_SANITIZER_UNDEFINED))
    set(DEFAULT_FUZZER ON)
  else()
    set(DEFAULT_FUZZER OFF)
  endif()

  option(sysarchPlayground_BUILD_FUZZ_TESTS "Enable fuzz testing executable" ${DEFAULT_FUZZER})

endmacro()

macro(sysarchPlayground_global_options)
  if(sysarchPlayground_ENABLE_IPO)
    include(cmake/InterproceduralOptimization.cmake)
    sysarchPlayground_enable_ipo()
  endif()

  sysarchPlayground_supports_sanitizers()

  if(sysarchPlayground_ENABLE_HARDENING AND sysarchPlayground_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR sysarchPlayground_ENABLE_SANITIZER_UNDEFINED
       OR sysarchPlayground_ENABLE_SANITIZER_ADDRESS
       OR sysarchPlayground_ENABLE_SANITIZER_THREAD
       OR sysarchPlayground_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    message("${sysarchPlayground_ENABLE_HARDENING} ${ENABLE_UBSAN_MINIMAL_RUNTIME} ${sysarchPlayground_ENABLE_SANITIZER_UNDEFINED}")
    sysarchPlayground_enable_hardening(sysarchPlayground_options ON ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()
endmacro()

macro(sysarchPlayground_local_options)
  if(PROJECT_IS_TOP_LEVEL)
    include(cmake/StandardProjectSettings.cmake)
  endif()

  add_library(sysarchPlayground_warnings INTERFACE)
  add_library(sysarchPlayground_options INTERFACE)

  include(cmake/CompilerWarnings.cmake)
  sysarchPlayground_set_project_warnings(
    sysarchPlayground_warnings
    ${sysarchPlayground_WARNINGS_AS_ERRORS}
    ""
    ""
    ""
    "")

  include(cmake/Linker.cmake)
  # Must configure each target with linker options, we're avoiding setting it globally for now

  if(NOT EMSCRIPTEN)
    include(cmake/Sanitizers.cmake)
    sysarchPlayground_enable_sanitizers(
      sysarchPlayground_options
      ${sysarchPlayground_ENABLE_SANITIZER_ADDRESS}
      ${sysarchPlayground_ENABLE_SANITIZER_LEAK}
      ${sysarchPlayground_ENABLE_SANITIZER_UNDEFINED}
      ${sysarchPlayground_ENABLE_SANITIZER_THREAD}
      ${sysarchPlayground_ENABLE_SANITIZER_MEMORY})
  endif()

  set_target_properties(sysarchPlayground_options PROPERTIES UNITY_BUILD ${sysarchPlayground_ENABLE_UNITY_BUILD})

  if(sysarchPlayground_ENABLE_PCH)
    target_precompile_headers(
      sysarchPlayground_options
      INTERFACE
      <vector>
      <string>
      <utility>)
  endif()

  if(sysarchPlayground_ENABLE_CACHE)
    include(cmake/Cache.cmake)
    sysarchPlayground_enable_cache()
  endif()

  include(cmake/StaticAnalyzers.cmake)
  if(sysarchPlayground_ENABLE_CLANG_TIDY)
    sysarchPlayground_enable_clang_tidy(sysarchPlayground_options ${sysarchPlayground_WARNINGS_AS_ERRORS})
  endif()

  if(sysarchPlayground_ENABLE_CPPCHECK)
    sysarchPlayground_enable_cppcheck(${sysarchPlayground_WARNINGS_AS_ERRORS} "" # override cppcheck options
    )
  endif()

  if(sysarchPlayground_ENABLE_COVERAGE)
    include(cmake/Tests.cmake)
    sysarchPlayground_enable_coverage(sysarchPlayground_options)
  endif()

  if(sysarchPlayground_WARNINGS_AS_ERRORS)
    check_cxx_compiler_flag("-Wl,--fatal-warnings" LINKER_FATAL_WARNINGS)
    if(LINKER_FATAL_WARNINGS)
      # This is not working consistently, so disabling for now
      # target_link_options(sysarchPlayground_options INTERFACE -Wl,--fatal-warnings)
    endif()
  endif()

  if(sysarchPlayground_ENABLE_HARDENING AND NOT sysarchPlayground_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR sysarchPlayground_ENABLE_SANITIZER_UNDEFINED
       OR sysarchPlayground_ENABLE_SANITIZER_ADDRESS
       OR sysarchPlayground_ENABLE_SANITIZER_THREAD
       OR sysarchPlayground_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    sysarchPlayground_enable_hardening(sysarchPlayground_options OFF ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()

endmacro()
