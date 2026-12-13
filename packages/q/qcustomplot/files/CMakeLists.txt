# Written for the dkbuild recipe: QCustomPlot's own build files are a qmake project (QCustomPlot-sharedlib/*.pro).
# This builds the same two things from the source archive: the Qt6 shared library (and a static one) and the header.
cmake_minimum_required(VERSION 3.16)
project(qcustomplot LANGUAGES CXX VERSION 2.1.1)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 REQUIRED COMPONENTS Widgets PrintSupport)

add_library(qcustomplot-qt6 SHARED qcustomplot.cpp qcustomplot.h)
set_target_properties(qcustomplot-qt6 PROPERTIES VERSION ${PROJECT_VERSION} SOVERSION 2)
target_compile_definitions(qcustomplot-qt6 PRIVATE QCUSTOMPLOT_COMPILE_LIBRARY)
target_link_libraries(qcustomplot-qt6 PUBLIC Qt6::Widgets Qt6::PrintSupport)

add_library(qcustomplot-qt6-static STATIC qcustomplot.cpp qcustomplot.h)
set_target_properties(qcustomplot-qt6-static PROPERTIES OUTPUT_NAME qcustomplot-qt6)
target_link_libraries(qcustomplot-qt6-static PUBLIC Qt6::Widgets Qt6::PrintSupport)

include(GNUInstallDirs)
install(TARGETS qcustomplot-qt6 qcustomplot-qt6-static
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR} ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR})
install(FILES qcustomplot.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
