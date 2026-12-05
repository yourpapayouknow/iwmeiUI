cmake_minimum_required(VERSION 3.25)
project(iwmeiUI LANGUAGES CXX)

if(NOT WIN32 OR NOT MSVC)
    message(FATAL_ERROR "iwmeiUI requires Windows and the MSVC toolchain.")
endif()

if(PROJECT_IS_TOP_LEVEL AND NOT DEFINED CMAKE_MSVC_RUNTIME_LIBRARY)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

set(core_ui_reference "${CMAKE_CURRENT_SOURCE_DIR}/reference/core-ui")
if(NOT EXISTS "${core_ui_reference}/CMakeLists.txt")
    message(FATAL_ERROR "Initialize the Core UI reference with git submodule update --init.")
endif()

if(TARGET core-ui)
    message(FATAL_ERROR "iwmeiUI requires its own native-only Core UI target.")
endif()

# 从参考框架的提交创建构建副本，只编译原生组件。
find_package(Git REQUIRED)
set(core_ui_dir "${CMAKE_CURRENT_BINARY_DIR}/core-ui-source")
set(core_ui_tar "${CMAKE_CURRENT_BINARY_DIR}/core-ui-source.tar")
set(native_patch "${CMAKE_CURRENT_SOURCE_DIR}/cmake/core-ui-native.patch")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${native_patch}")
execute_process(
    COMMAND "${GIT_EXECUTABLE}" -C "${core_ui_reference}" archive
            --format=tar "--output=${core_ui_tar}" HEAD
            CMakeLists.txt LICENSE cmake docs include src third_party
    COMMAND_ERROR_IS_FATAL ANY
)
file(MAKE_DIRECTORY "${core_ui_dir}")
file(ARCHIVE_EXTRACT INPUT "${core_ui_tar}" DESTINATION "${core_ui_dir}")
file(REMOVE "${core_ui_tar}")
execute_process(
    COMMAND "${CMAKE_COMMAND}" -E env "GIT_CEILING_DIRECTORIES=${CMAKE_CURRENT_BINARY_DIR}"
            "${GIT_EXECUTABLE}" apply --no-index "${native_patch}"
    WORKING_DIRECTORY "${core_ui_dir}"
    COMMAND_ERROR_IS_FATAL ANY
)
set(UI_CORE_STATIC ON)
set(UI_CORE_NATIVE_ONLY ON)
set(UI_CORE_BUILD_INTERNAL_TESTS OFF)
add_subdirectory("${core_ui_dir}" core-ui EXCLUDE_FROM_ALL)

add_library(iwmeiui STATIC src/iwmeiui.cpp)
add_library(iwmeiui::iwmeiui ALIAS iwmeiui)
target_compile_features(iwmeiui PUBLIC cxx_std_17)
target_compile_options(iwmeiui PRIVATE /utf-8)
target_include_directories(iwmeiui PUBLIC include PRIVATE src "${core_ui_dir}/src/ui")
target_link_libraries(iwmeiui PUBLIC core-ui)

if(PROJECT_IS_TOP_LEVEL)
    add_executable(iwmeiui-demo WIN32 demo/main.cpp)
    target_compile_options(iwmeiui-demo PRIVATE /utf-8)
    target_include_directories(iwmeiui-demo PRIVATE src demo)
    target_link_libraries(iwmeiui-demo PRIVATE iwmeiui::iwmeiui)
    enable_testing()
    add_test(NAME iwmeiui-smoke COMMAND iwmeiui-demo --self-test)
endif()
