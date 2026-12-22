cmake_minimum_required(VERSION 3.21)

project(Sprout VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick QuickShapes Svg)
# Optional: sound effects and spoken prompts.
find_package(Qt6 6.8 QUIET COMPONENTS Multimedia TextToSpeech)

qt_standard_project_setup(REQUIRES 6.8)
include(GNUInstallDirs)

add_subdirectory(framework)
add_subdirectory(app)
