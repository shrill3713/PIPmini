cmake_minimum_required(VERSION 3.13)

SET(CMAKE_BUILD_TYPE "Debug")
SET(CMAKE_BUILD_TYPE "Release")

set(CMAKE_OSX_DEPLOYMENT_TARGET 11.0)

project(PiP)

add_compile_options(-fobjc-arc -Wno-deprecated-declarations -Wno-format
  "-ffile-prefix-map=${CMAKE_SOURCE_DIR}=." "-ffile-prefix-map=${CMAKE_BINARY_DIR}=."
)
find_package(Python3 REQUIRED COMPONENTS Interpreter)

set(frameworks AVFoundation Cocoa VideoToolbox AudioToolbox CoreMedia QuartzCore OpenGL Metal MetalKit PIP SkyLight ScreenCaptureKit)
list(TRANSFORM frameworks PREPEND "-framework ")

set(AIRPLAY_SUPPORT_ENABLED 1)

file(GLOB_RECURSE pip_src CONFIGURE_DEPENDS "pip/*.m")
add_executable(pip ${pip_src})
target_include_directories(pip PRIVATE
  ${CMAKE_CURRENT_SOURCE_DIR}
  pip/priv_headers
)
target_link_libraries(pip PUBLIC -fobjc-link-runtime
  "-F /System/Library/PrivateFrameworks"
  "-F /System/Volumes/Data/Library/Developer/CommandLineTools/SDKs/MacOSX12.3.sdk/System/Library/Frameworks"
  ${frameworks}
)

if(${AIRPLAY_SUPPORT_ENABLED} EQUAL 1)
  file(GLOB_RECURSE airplay_src CONFIGURE_DEPENDS "airplay*/*.c")
  add_library(airplay ${airplay_src})
  target_link_libraries(pip PUBLIC airplay)
  target_include_directories(pip PRIVATE airplay airplay_sender)
else()
  target_compile_definitions(pip PUBLIC NO_AIRPLAY)
endif()

# The command-line executable uses the same localization resources as PiP.app.
add_custom_target(pip_localizations ALL)
foreach(language en zh-Hans zh-Hant ja ko ru)
  add_custom_command(TARGET pip_localizations POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_directory
      "${CMAKE_CURRENT_SOURCE_DIR}/pip/${language}.lproj"
      "${CMAKE_CURRENT_BINARY_DIR}/${language}.lproj")
endforeach()
add_dependencies(pip pip_localizations)

add_custom_command(TARGET pip POST_BUILD
  COMMAND codesign --force --timestamp=none --sign - "$<TARGET_FILE:pip>"
  COMMAND ${Python3_EXECUTABLE} "${CMAKE_SOURCE_DIR}/scripts/macos_privacy.py"
    "$<TARGET_FILE:pip>" --build-path "${CMAKE_SOURCE_DIR}" --build-path "${CMAKE_BINARY_DIR}"
  VERBATIM)
