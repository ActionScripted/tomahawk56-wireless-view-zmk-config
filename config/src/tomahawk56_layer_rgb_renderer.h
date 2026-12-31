/*
 * Tomahawk56 per-key layer lighting renderer
 * SPDX-License-Identifier: MIT
 */

#pragma once

#include <stdint.h>

/* L_SET in tomahawk56.keymap. */
#define SETTINGS_LAYER 4

int tomahawk56_layer_rgb_render(uint8_t active_layer, uint8_t brightness);
int tomahawk56_layer_rgb_clear(void);
