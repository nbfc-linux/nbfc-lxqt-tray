cmake_minimum_required(VERSION 3.16)
project(nbfc-lxqt-tray VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Widgets)

include(GNUInstallDirs)

set(DATA_DIR "${CMAKE_INSTALL_FULL_DATADIR}/nbfc-lxqt-tray")
configure_file(src/config.h.in config.h @ONLY)

add_library(nbfc MODULE
    src/plugin.cpp
    # Vendored nbfc client library (update_nbfc_lib.sh); the .c sources are
    # compiled with the C compiler — project() above enables the C language.
    src/nbfc.c
    src/nxjson.c
)

target_include_directories(nbfc PRIVATE ${CMAKE_CURRENT_BINARY_DIR})
target_link_libraries(nbfc PRIVATE Qt6::Widgets)

install(TARGETS nbfc LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}/lxqt-panel)
install(FILES nbfc.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/lxqt/lxqt-panel)
install(FILES tray.ico DESTINATION ${DATA_DIR})