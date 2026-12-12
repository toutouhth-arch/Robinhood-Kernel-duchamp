/* SPDX-License-Identifier: GPL-2.0-only */
/*
 * Robinhood Kernel - OPlus (ColorOS) compatibility glue for Xiaomi duchamp.
 */
#ifndef _ROBINHOOD_OPLUS_H_
#define _ROBINHOOD_OPLUS_H_

#include <linux/types.h>

/*
 * Returns true and sets *project when an OPlus project number is known:
 *  1. CONFIG_ROBINHOOD_OPLUS_PROJECT, when it is not 0
 *  2. otherwise "hwid.project=" from the Xiaomi kernel command line
 */
bool robinhood_project_fallback(unsigned int *project);

#endif /* _ROBINHOOD_OPLUS_H_ */
