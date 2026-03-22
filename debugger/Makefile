
CC = clang
SDL2_CFLAGS = $(shell sdl2-config --cflags)
SDL2_LIBS = $(shell sdl2-config --libs)
CFLAGS = -O3 -ggdb -flto $(SDL2_CFLAGS)
LFLAGS = -L ../intermediates -lshoebill_core $(SDL2_LIBS) -ledit -framework AudioToolbox

all: debugger

debugger: Makefile debugger.c ../intermediates/libshoebill_core.a
	$(CC) $(CFLAGS) $(LFLAGS) debugger.c -o debugger

clean:
	rm -rf debugger
