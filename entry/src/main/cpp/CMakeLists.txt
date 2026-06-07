cmake_minimum_required(VERSION 3.5.0)
project(v2rayhoscore)

set(NATIVE_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
set(XRAY_PREBUILT_DIR ${NATIVE_ROOT_PATH}/prebuilt/arm64-v8a)

if(DEFINED PACKAGE_FIND_FILE)
    include(${PACKAGE_FIND_FILE})
endif()

add_library(v2rayhoscore SHARED napi_init.cpp)

target_include_directories(v2rayhoscore PRIVATE
    ${NATIVE_ROOT_PATH}
    ${XRAY_PREBUILT_DIR})

target_link_libraries(v2rayhoscore PUBLIC
    libace_napi.z.so
    libdl.so)

if(EXISTS "${XRAY_PREBUILT_DIR}/libxray.so")
    add_custom_command(TARGET v2rayhoscore POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${XRAY_PREBUILT_DIR}/libxray.so"
        "$<TARGET_FILE_DIR:v2rayhoscore>/libxray.so")
endif()
