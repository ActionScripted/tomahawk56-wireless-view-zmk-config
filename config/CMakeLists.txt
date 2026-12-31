# Patch the downloaded sources before they compile. Local builds share one checkout
# between images, so the patches do not depend on the image.
foreach(project zmk zmk-rgbled-widget)
  set(checkout "${APPLICATION_SOURCE_DIR}/../../${project}")
  set(patch "${CMAKE_CURRENT_SOURCE_DIR}/patches/${project}.patch")

  # CI caches checkouts after a build, so they may hold an older patch.
  if(DEFINED ENV{CI})
    execute_process(COMMAND git checkout -- . WORKING_DIRECTORY "${checkout}")
  endif()

  execute_process(COMMAND git apply --reverse --check "${patch}"
    WORKING_DIRECTORY "${checkout}" RESULT_VARIABLE not_applied ERROR_QUIET)
  if(not_applied)
    execute_process(COMMAND git apply "${patch}"
      WORKING_DIRECTORY "${checkout}" RESULT_VARIABLE failed)
    if(failed)
      message(FATAL_ERROR
        "${patch} does not apply to ${checkout}.\n"
        "If the checkout holds an older version of the patch, discard it with\n"
        "  git -C ${checkout} checkout -- .\n"
        "Otherwise the upstream code changed and the patch needs updating.")
    endif()
  endif()
endforeach()

target_sources(app PRIVATE src/tomahawk56_fatal.c)

target_sources_ifdef(CONFIG_TOMAHAWK56_LAYER_RGB app PRIVATE
  src/tomahawk56_layer_rgb.c
  src/tomahawk56_layer_rgb_renderer.c)

# Re-stamp every build so a flashed image differs from the last image booted.
if(CONFIG_TOMAHAWK56_STUDIO_RESET_ON_FLASH)
  set(TOMAHAWK56_BUILD_ID_DIR "${CMAKE_CURRENT_BINARY_DIR}/include/generated")
  set(TOMAHAWK56_BUILD_ID_HEADER "${TOMAHAWK56_BUILD_ID_DIR}/tomahawk56_build_id.h")

  add_custom_target(tomahawk56_build_id ALL
    BYPRODUCTS "${TOMAHAWK56_BUILD_ID_HEADER}"
    COMMAND ${CMAKE_COMMAND}
            "-DTOMAHAWK56_BUILD_ID_HEADER=${TOMAHAWK56_BUILD_ID_HEADER}"
            -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/tomahawk56_build_id.cmake"
    COMMENT "Stamping the Tomahawk56 build id")

  add_dependencies(app tomahawk56_build_id)
  target_include_directories(app PRIVATE "${TOMAHAWK56_BUILD_ID_DIR}")
  target_sources(app PRIVATE src/tomahawk56_studio_reset.c)
endif()
