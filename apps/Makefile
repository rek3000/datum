# Builds datum-theme. Usage: make OUT=/path/to/datum-theme
OUT ?= datum-theme

$(OUT): datum-theme.c
	@mkdir -p $(dir $(OUT))
	cc -O2 -Wall -o $@ datum-theme.c $$(pkg-config --cflags --libs libsystemd)
