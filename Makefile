#
#  makefile
#
#  Created on: March 19th,2020.
#  Author: Jonta
#  DevTool: Eclipse or Vim
#  Cross Compile Toolchain is MinGW64 or GCC4.8 or later
#####################################################################

CROSS_COMPILE ?=
ARCH ?= 

-include gcc.mk

#$(warning CMD = $(strip ${MAKECMDGOALS}))

COMPILE_PATH ?= .objs/$(ARCH)

#######################compile library###############################
#LIB_SRCS_PATH += ./src
MOUDLE_NAME = posix
LIB_SRCS_PATH += ./lib/libposix
SOVERSION = 1
SONAME = ${COMPILE_PATH}/lib${MOUDLE_NAME}.so
SOFLAGS += -Wl,-soname,${SONAME}.${SOVERSION}
#####################################################################
#########################binary######################################
.PHONY: all test install clean cleanall target predir

SRCS_PATH += ./
CFLAGS	+= 
LIBDIR = ./lib
BINDIR = 
TARGET = 

DEBUG_SUFFIX = debug

$(shell mkdir -p ${LIBDIR})
$(shell mkdir -p ${BINDIR})
$(foreach dir,$(SRCS_PATH),$(shell mkdir -p ${COMPILE_PATH}/${dir}))

SRCS_CPP := $(foreach dir,$(SRCS_PATH),$(wildcard $(dir)/*.cpp))
SRCS_C 	:= $(foreach dir,$(SRCS_PATH),$(wildcard $(dir)/*.c))

CPP_OBJS = $(patsubst %.cpp,${COMPILE_PATH}/%.o,${SRCS_CPP})
C_OBJS = $(patsubst %.c,${COMPILE_PATH}/%.o, ${SRCS_C})

OBJS = $(patsubst %.cpp,${COMPILE_PATH}/%.o,${SRCS_CPP})
OBJS += $(patsubst %.c,${COMPILE_PATH}/%.o, ${SRCS_C})

ASOBJS = $(patsubst %.cpp,${COMPILE_PATH}/%.s, ${SRCS_CPP})
ASOBJS += $(patsubst %.c,${COMPILE_PATH}/%.s, ${SRCS_CPP})

DEPS := $(OBJS:.o=.d)

#$(warning CompileDate:$(shell date +%Y-%m-%d\ %H:%M:%S\))
#$(warning CFLAGS = ${CFLAGS})
#####################################################################

#TEST_SRCS	+=	$(foreach dir,$(TEST_SRCS_PATH),$(wildcard $(dir)/*.cpp))
#TEST_OBJS	=	$(patsubst %.cpp,${COMPILE_PATH}/%.o,$(TEST_SRCS))
#TEST_OBJS_DBG	=	$(patsubst %.cpp,${COMPILE_PATH}/%.$(DEBUG_SUFFIX).o,$(TEST_SRCS))
#TEST_CPP_OBJD := $(patsubst %.o, %.cpp.d, $(TEST_OBJS))
#TEST_CPP_OBJD_DBG := $(patsubst %.o, %.cpp.d.debug, $(TEST_OBJS))

$(shell echo ${SRCS_CPP} > compiled_filelist.txt)
#$(shell sed -i "s/ /\n/g" default_filelist.txt)

#install Ver

all:$(TARGET)

#Ver:
#	@echo "static const char svnversion[] = \"`svnversion ${SVNVER_PATH}`\";">$(VERSION_REAL)
#	@echo "static const uint32 r_major = $(R_MAJOR);">>$(VERSION_REAL)
#	@echo "static const uint32 r_minor = $(R_MINOR);">>$(VERSION_REAL)
#	@echo "static const uint32 r_revision = $(R_REVISION);">>$(VERSION_REAL)

#####################################################################
#
#  for libs
#
#####################################################################
.PHONY: all test share sharelib sharedebug static staticlib staticdebug lib 

#define CONFIGLIB
#$(info echo 4-$(1) $(2))
#CFLAGS += -Wl,-wrap,malloc -Wl,-wrap,free -Wl,-wrap,calloc -Wl,-wrap,realloc
#endef
#$(call CONFIGLIB)


$(shell mkdir -p ${LIBDIR})
$(foreach dir,$(LIB_SRCS_PATH),$(shell mkdir -p ${COMPILE_PATH}/${dir}))

LIB_SRCS_CPP := $(foreach dir,$(LIB_SRCS_PATH),$(wildcard $(dir)/*.cpp))
LIB_SRCS_C 	 := $(foreach dir,$(LIB_SRCS_PATH),$(wildcard $(dir)/*.c))

LIB_CPP_OBJS  = $(patsubst %.cpp,${COMPILE_PATH}/%.o,${LIB_SRCS_CPP})
LIB_C_OBJS    = $(patsubst %.c,${COMPILE_PATH}/%.o, ${LIB_SRCS_C})

LIB_OBJS      = $(patsubst %.cpp,${COMPILE_PATH}/%.o,${LIB_SRCS_CPP})
LIB_OBJS     += $(patsubst %.c,${COMPILE_PATH}/%.o, ${LIB_SRCS_C})

LIB_CPP_OBJD := $(patsubst %.o, %.d, $(LIB_CPP_OBJS))
LIB_C_OBJD   :=	$(patsubst %.o, %.d, $(LIB_C_OBJS))


STATIC_LIB_TARGET = ${COMPILE_PATH}/$(LIBDIR)/lib$(MOUDLE_NAME).a
SHARED_LIB_TARGET = ${COMPILE_PATH}/$(LIBDIR)/${SONAME}.${SOVERSION}

STATICLIB    += $(STATIC_LIB_TARGET)
SHARDLIB     += $(SHARED_LIB_TARGET)

#libshared:$(SHARDLIB)
#-rdynamic is a link flag that addpend all symbols to table .dynsym

sharelib:$(SHARDLIB)
staticlib:${STATICLIB}

$(STATICLIB): $(LIB_OBJS)
	$(AR) $(ARFLAGS) $(AFLAGS) $@ $^
	$(RANLIB) $@

$(SHARDLIB): $(LIB_C_OBJS) $(LIB_OBJS)
	@-rm -rf ./lib/*.so*
	$(CPP) -shared ${DEPLIBS} ${SOFLAGS} ${CFLAGS} $(CFLAGS_NDBG) -o $@ $^
	@ln -s ${SONAME}.${SOVERSION} $(LIBDIR)/${SONAME}
	$(STRIP) $@

#####################################################################


$(TARGET):  $(OBJS)
	-@mkdir -p $(dir $@) 
	$(CPP) -o $@ $^ ${DEPLIBS} $(LDFLAGS) $(CFLAGS)
#	$(STRIP) $@


as:$(ASOBJS)

#compile
${COMPILE_PATH}/%.$(DEBUG_SUFFIX).o:%.cpp
	$(CPP) -c $(CFLAGS) $(CFLAGS_DBG) $< -o $@

${COMPILE_PATH}/%.$(DEBUG_SUFFIX).o:%.c
	$(CC) -c $(CFLAGS) $(CFLAGS_DBG) $< -o $@

#MT with target file of .o and .d
#MP will generate fake target xx.h:
#MF will write dependent files path to .d:
#MMD will generate dependent file of .d :
${COMPILE_PATH}/%.o:%.cpp
	$(CPP) -c $(CXXFLAGS) $(_CCFLAGS) $(_CXXFLAGS) -MMD -MP -MF"$(@:%.o=%.d)" -MT"$@" -MT"$(@:%.o=%.d)" -o "$@" "$<"

${COMPILE_PATH}/%.o:%.c
	$(CC) -c $(_CCFLAGS) -MMD -MP -MF"$(@:%.o=%.d)" -MT"$@" -MT"$(@:%.o=%.d)" -o "$@" "$<"

${COMPILE_PATH}/%.o:%.s
	$(CC) -c $(_CCFLAGS) -MMD -MP -MF"$(@:%.o=%.d)" -MT"$@" -MT"$(@:%.o=%.d)" -o "$@" "$<"

${COMPILE_PATH}/%.s:%.cpp
	$(CC) -S $(CXXFLAGS) $(_CCFLAGS) $(_CXXFLAGS) -MMD -MP -MF"$(@:%.s=%.d)" -MT"$@" -MT"$(@:%.s=%.d)" -o "$@" "$<"

${COMPILE_PATH}/%.s:%.c
	$(CC) -S $(_CCFLAGS) -MMD -MP -MF"$(@:%.s=%.d)" -MT"$@" -MT"$(@:%.s=%.d)" -o "$@" "$<"



$(TEST_TARGET):$(TEST_OBJS) $(LIB_TARGET) $(EXTLIBS)
	$(RM) -f $@
	$(AR) $(AFLAGS) $@ $^

$(TEST_TARGET_DBG):$(TEST_OBJS_DBG) $(LIB_TARGET_DBG) $(EXTLIBS)
	$(CPP) -o $@ $^ $(LDFLAGS) -ldl

test1: $(TEST_TARGET)

clean:
	$(RM) $(TARGET) $(OBJS) $(DEPS) -r $(COMPILE_PATH)/* ./compiled_filelist.txt 

libclean:
	$(RM) -r ./lib/{*.so*,*.a}

