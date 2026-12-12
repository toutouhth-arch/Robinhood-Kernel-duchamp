#!/usr/bin/env bash
# Robinhood Kernel - add the ADIOS I/O scheduler to a GKI 6.1 tree.
#
# Usage: scripts/adios.sh <adios_repo_dir> <gki_common_dir>
set -euo pipefail

ADIOS="$1"
COMMON="$2"
B="$COMMON/block"
PATCH="$ADIOS/patches/stable/0001-linux6.12.44-ADIOS-3.3.0.patch"

echo "==> ADIOS: block/adios.c"
awk '/^\+\+\+ b\/block\/adios.c/{f=1;next} f&&/^diff --git/{f=0} f&&/^@@/{next} f&&/^\\ No newline/{next} f{sub(/^\+/,""); print}' \
	"$PATCH" > "$B/adios.c"
test -s "$B/adios.c"

python3 - "$B" "$COMMON/arch/arm64/configs/gki_defconfig" <<'PY'
import sys
b, defconfig = sys.argv[1], sys.argv[2]

def sub(text, old, new, what):
    assert old in text, "ADIOS: not found: " + what
    return text.replace(old, new, 1)

# Linux 6.1 API
a = open(b + "/adios.c").read()
a = sub(a, '#include "blk-mq-sched.h"\n',
        '#include "blk-mq-sched.h"\n\n'
        '/* Linux 6.1: insert_requests() takes a bool at_head */\n'
        'typedef bool blk_insert_t;\n'
        '#define BLK_MQ_INSERT_AT_HEAD true\n', "includes")
a = sub(a, '!!(q->limits.features & BLK_FEAT_ROTATIONAL)', '!blk_queue_nonrot(q)', "rotational")
a = sub(a, 'timer_shutdown_sync(&ad->update_timer)', 'del_timer_sync(&ad->update_timer)', "timer")
assert "BLK_FEAT_" not in a and "timer_shutdown" not in a
open(b + "/adios.c", "w").write(a)

# Kconfig
k = open(b + "/Kconfig.iosched").read()
if "MQ_IOSCHED_ADIOS" not in k:
    add = ("config MQ_IOSCHED_ADIOS\n\ttristate \"Adaptive Deadline I/O scheduler\"\n\tdefault y\n"
           "\thelp\n\t  Adaptive Deadline I/O Scheduler (ADIOS).\n\n"
           "config MQ_IOSCHED_DEFAULT_ADIOS\n\tbool \"ADIOS as default MQ I/O scheduler\"\n"
           "\tdepends on MQ_IOSCHED_ADIOS=y\n\tdefault y\n\n")
    k = sub(k, "config IOSCHED_BFQ", add + "config IOSCHED_BFQ", "Kconfig.iosched")
    open(b + "/Kconfig.iosched", "w").write(k)

# Makefile
m = open(b + "/Makefile").read()
if "adios.o" not in m:
    m = sub(m, "obj-$(CONFIG_MQ_IOSCHED_KYBER)\t+= kyber-iosched.o\n",
            "obj-$(CONFIG_MQ_IOSCHED_KYBER)\t+= kyber-iosched.o\n"
            "obj-$(CONFIG_MQ_IOSCHED_ADIOS)\t+= adios.o\n", "block/Makefile")
    open(b + "/Makefile", "w").write(m)

# Default scheduler: ADIOS for every blk-mq queue
e = open(b + "/elevator.c").read()
if "CONFIG_MQ_IOSCHED_DEFAULT_ADIOS" not in e:
    start = e.index("static struct elevator_type *elevator_get_default(")
    anchor = "\tif (q->nr_hw_queues != 1 &&\n"
    i = e.index(anchor, start)
    ins = ('#ifdef CONFIG_MQ_IOSCHED_DEFAULT_ADIOS\n'
           '\treturn elevator_get(q, "adios", false);\n#endif\n')
    e = e[:i] + ins + e[i:]
    open(b + "/elevator.c", "w").write(e)

with open(defconfig, "a") as f:
    f.write("CONFIG_MQ_IOSCHED_ADIOS=y\nCONFIG_MQ_IOSCHED_DEFAULT_ADIOS=y\n")
PY

grep -m1 -n 'ADIOS_VERSION' "$B/adios.c"
grep -n -A12 'elevator_get_default(struct' "$B/elevator.c"
echo "==> ADIOS: done"
