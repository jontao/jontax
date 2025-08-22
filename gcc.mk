CPP	= echo " g++ $@"; $(CROSS_COMPILE)g++
CC	= echo " gcc $@"; $(CROSS_COMPILE)gcc
LD	= echo " ld  $@"; $(CROSS_COMPILE)ld
AR  = echo " ar  $@"; $(CROSS_COMPILE)ar
RM	= echo " RM  $@"; rm -f
STRIP	= echo " strip  $@"; $(CROSS_COMPILE)strip
OBJCOPY   = echo " OBJCOPY  $@"; ${CROSS_COMPILE}objcopy
RANLIB = echo " RANLIB  $@"; ${CROSS_COMPILE}ranlib

ARCHFLAGS = -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=soft
CCFLAGS   = ARCHFLAGS
_CCFLAGS  = -Wall -nostdinc -fno-stack-protector -fno-builtin -Wno-pragmas -fno-pie -Wno-write-strings -mno-thumb-interwork   
_CXXFLAGS =  -fno-rtti -fno-exceptions -fno-sized-deallocation -std=c++03  -ffunction-sections
CXXFLAGS  = $(ARCHFLAGS)  -Ilib/libstd -include lib/liballoc/Allocator.h
ASFLAGS   = $(ARCHFLAGS) -Wall  -nostdinc
LINKUSER  = -T user.ld
LINKKERN  = -T kernel.ld
LINKEXTRA = 
LINKFLAGS = $(ARCHFLAGS) -static -nostdlib -nostartfiles -nodefaultlibs -Wl,--gc-sections 
LINKFLAGS += $(LINKUSER)
LINKEXTRA += $(LINKEXTRA)
#LINKCOM   = '$LINK -o $TARGET $LINKFLAGS -Wl,--start-group -lgcc $__RPATH $SOURCES $_LIBDIRFLAGS $_LIBFLAGS -Wl,--end-group'
ARFLAGS    =  -rc

if DEBUG:
   _CCFLAGS +=  -g3  -O0  -D__ASSERT__
else:
   _CCFLAGS +=  -g3  -O3 

