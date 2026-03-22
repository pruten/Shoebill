#!/bin/bash

set -e

CC=clang
SDL2_CFLAGS=$(sdl2-config --cflags)
SDL2_LIBS=$(sdl2-config --libs)

if [ ! -f ../intermediates/libshoebill_core.a ]; then
    echo "Error: core library not built. Run 'make core' from the project root first."
    exit 1
fi

cmd="$CC -O3 -ggdb -flto $SDL2_CFLAGS sdl.c -L../intermediates -lshoebill_core $SDL2_LIBS -framework AudioToolbox -lpthread -o shoebill"
echo $cmd
$cmd
echo "Build successful: sdl-gui/shoebill"
