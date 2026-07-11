cmake_minimum_required(VERSION 3.25)

project(Belugaga
    VERSION 0.1.0
    DESCRIPTION "Lightweight modern video editor"
    LANGUAGES CXX
)

# ─── C++ Standard ───────────────────────────────────────────
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# ─── Qt Auto-processing ────────────────────────────────────
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

# ─── Output directories ────────────────────────────────────
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)

# ─── Find Dependencies ─────────────────────────────────────

# Qt 6
find_package(Qt6 6.5 REQUIRED COMPONENTS
    Core
    Gui
    Quick
    QuickControls2
    Multimedia
    Widgets
)
qt_standard_project_setup()

# MLT Framework via pkg-config
find_package(PkgConfig REQUIRED)
pkg_check_modules(MLT REQUIRED IMPORTED_TARGET mlt-framework-7)
pkg_check_modules(MLTXX REQUIRED IMPORTED_TARGET mlt++-7)

message(STATUS "──────────────────────────────────────")
message(STATUS "Belugaga v${PROJECT_VERSION}")
message(STATUS "  Qt6:    ${Qt6_VERSION}")
message(STATUS "  MLT:    ${MLT_VERSION}")
message(STATUS "  MLT++:  ${MLTXX_VERSION}")
message(STATUS "  C++:    ${CMAKE_CXX_STANDARD}")
message(STATUS "  Build:  ${CMAKE_BUILD_TYPE}")
message(STATUS "──────────────────────────────────────")

# ─── Subdirectories ─────────────────────────────────────────
add_subdirectory(src)

# ─── Testing (optional) ────────────────────────────────────
option(BELUGAGA_BUILD_TESTS "Build unit tests" OFF)
if(BELUGAGA_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()
