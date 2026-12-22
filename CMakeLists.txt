cmake_minimum_required(VERSION 3.16)
project(nbfc-lxqt-tray VERSION 1.0.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

# Build against the Qt version the distribution's LXQt panel uses: a panel
# plugin must match its host process's Qt ABI (Qt5 panel + Qt6 plugin fails
# to load). Qt6 wins where both are available.
find_package(QT NAMES Qt6 Qt5 REQUIRED COMPONENTS Widgets)
find_package(Qt${QT_VERSION_MAJOR} REQUIRED COMPONENTS Widgets)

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
target_link_libraries(nbfc PRIVATE Qt${QT_VERSION_MAJOR}::Widgets)

install(TARGETS nbfc LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}/lxqt-panel)
install(FILES nbfc.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/lxqt/lxqt-panel)
install(FILES tray.ico DESTINATION ${DATA_DIR})