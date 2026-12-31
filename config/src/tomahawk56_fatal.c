/*
 * Tomahawk56 fatal error recovery
 * SPDX-License-Identifier: MIT
 */

#include <zephyr/fatal.h>
#include <zephyr/kernel.h>
#include <zephyr/logging/log_ctrl.h>
#include <zephyr/sys/reboot.h>

/* Zephyr's default handler halts, leaving a dead keyboard until power is cycled. */
void k_sys_fatal_error_handler(unsigned int reason, const struct arch_esf *esf) {
    ARG_UNUSED(reason);
    ARG_UNUSED(esf);

    LOG_PANIC();
    sys_reboot(SYS_REBOOT_WARM);
}
