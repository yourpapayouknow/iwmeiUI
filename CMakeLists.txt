cmake_minimum_required(VERSION 3.25)
project(iwmeiUI LANGUAGES CXX)

if(NOT WIN32 OR NOT MSVC)
    message(FATAL_ERROR "iwmeiUI requires Windows and the MSVC toolchain.")
endif()

if(PROJECT_IS_TOP_LEVEL AND NOT DEFINED CMAKE_MSVC_RUNTIME_LIBRARY)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

# UI 框架源码随本仓库一起维护，直接参与构建。
set(ui_dir "${CMAKE_CURRENT_SOURCE_DIR}/src/core")
if(NOT EXISTS "${ui_dir}/CMakeLists.txt")
    message(FATAL_ERROR "Missing UI sources at ${ui_dir}.")
endif()

if(TARGET core-ui)
    message(FATAL_ERROR "iwmeiUI must own its native-only UI target.")
endif()

set(UI_CORE_STATIC ON)
set(UI_CORE_NATIVE_ONLY ON)
set(UI_CORE_BUILD_INTERNAL_TESTS OFF)
add_subdirectory("${ui_dir}" core EXCLUDE_FROM_ALL)

add_library(iwmeiui STATIC src/iwmeiui.cpp)
add_library(iwmeiui::iwmeiui ALIAS iwmeiui)
target_compile_features(iwmeiui PUBLIC cxx_std_17)
target_compile_options(iwmeiui PRIVATE /utf-8)
target_include_directories(iwmeiui PUBLIC include PRIVATE src "${ui_dir}")
target_link_libraries(iwmeiui PUBLIC core-ui)

if(PROJECT_IS_TOP_LEVEL)
    add_executable(iwmeiui-demo WIN32 demo/main.cpp)
    target_compile_options(iwmeiui-demo PRIVATE /utf-8)
    target_include_directories(iwmeiui-demo PRIVATE src demo)
    target_link_libraries(iwmeiui-demo PRIVATE iwmeiui::iwmeiui)
    enable_testing()
    add_test(NAME iwmeiui-smoke COMMAND iwmeiui-demo --self-test)
endif()
