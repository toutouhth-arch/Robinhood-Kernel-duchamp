### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers
## Robinhood Kernel for POCO X6 Pro / Redmi K70E (duchamp) by @dv_Achraf

### AnyKernel setup
# global properties
properties() { '
kernel.string=Robinhood Kernel by @dv_Achraf
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=duchamp
device.name2=duchamp_global
device.name3=
device.name4=
device.name5=
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties

### AnyKernel install
## boot shell variables
BLOCK=boot;
IS_SLOT_DEVICE=auto;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;

# boot install: replace only the kernel Image, keep ramdisk and vendor modules
split_boot;
flash_boot;
## end boot install
