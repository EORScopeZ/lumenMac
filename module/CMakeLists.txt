cmake_minimum_required(VERSION 3.25)
project(lumen)

set(CMAKE_CXX_STANDARD 26)
set(CMAKE_BUILD_TYPE Release)
set(CMAKE_OSX_DEPLOYMENT_TARGET "11.0")
set(CMAKE_OSX_ARCHITECTURES "arm64")

set(CMAKE_CXX_FLAGS "-stdlib=libc++ -fvisibility=hidden -fvisibility-inlines-hidden -dynamiclib -Wl,-x -Wl,-S -Wunused-command-line-argument")
set(CMAKE_SHARED_LINKER_FLAGS "-dynamiclib -Wl,-x -Wl,-S")

add_library(lumen SHARED
    src/main.cpp
)

include_directories(.)
add_subdirectory(${CMAKE_SOURCE_DIR}/dependencies/luau)

find_library(APPLE_FWK_FOUNDATION Foundation REQUIRED)
find_library(APPLE_FWK_QUARTZ_CORE QuartzCore REQUIRED)
find_library(APPLE_FWK_GAMECONTROLLER GameController REQUIRED)
find_library(APPLE_FWK_CORE_GRAPHICS CoreGraphics REQUIRED)
find_library(APPLE_FWK_METAL Metal REQUIRED)
find_library(APPLE_FWK_METAL_KIT MetalKit REQUIRED)
find_library(APPLE_FWK_APP_KIT AppKit REQUIRED)
find_library(APPLE_FWK_SECURITY Security REQUIRED)
find_package(ZLIB REQUIRED)
find_package(CURL REQUIRED)

target_include_directories(lumen PRIVATE
    ${CMAKE_SOURCE_DIR}/obfuscation
    ${CMAKE_SOURCE_DIR}/dependencies/imgui
)

target_link_libraries(lumen PRIVATE
        ${CMAKE_SOURCE_DIR}/dependencies/IXWebSocket/build/libixwebsocket.a
        ${CMAKE_SOURCE_DIR}/dependencies/lz4/lib/liblz4.a
        ${CMAKE_SOURCE_DIR}/dependencies/openssl/libcrypto.a
        ${CMAKE_SOURCE_DIR}/dependencies/openssl/libssl.a
        ${CMAKE_SOURCE_DIR}/dependencies/xxhash/libxxhash.a
        ${CMAKE_SOURCE_DIR}/dependencies/tinyhook/libtinyhook.a
        ${CMAKE_SOURCE_DIR}/dependencies/zstd/lib/libzstd.a
        ${CMAKE_SOURCE_DIR}/dependencies/imgui/libimgui.a
        Luau.Ast
        Luau.Compiler
        Luau.VM
        ZLIB::ZLIB
        CURL::libcurl
        ${APPLE_FWK_FOUNDATION}
        ${APPLE_FWK_QUARTZ_CORE}
        ${APPLE_FWK_GAMECONTROLLER}
        ${APPLE_FWK_METAL}
        ${APPLE_FWK_CORE_GRAPHICS}
        ${APPLE_FWK_METAL_KIT}
        ${APPLE_FWK_APP_KIT}
        ${APPLE_FWK_SECURITY}
)

set_target_properties(lumen PROPERTIES OUTPUT_NAME "Lumen" SUFFIX ".dylib")

set(CMAKE_C_COMPILER_LAUNCHER ccache)
set(CMAKE_CXX_COMPILER_LAUNCHER ccache)
set(CPACK_PROJECT_NAME ${PROJECT_NAME})
set(CPACK_PROJECT_VERSION ${PROJECT_VERSION})
include(CPack)
