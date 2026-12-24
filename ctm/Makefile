# Builds datum-ctm. Usage: make OUT=/path/to/datum-ctm
OUT ?= datum-ctm
GEN = $(dir $(OUT))
XML = hyprland-ctm-control-v1.xml

$(OUT): datum-ctm.c $(XML)
	@mkdir -p $(GEN)
	wayland-scanner client-header $(XML) $(GEN)ctm-protocol.h
	wayland-scanner private-code $(XML) $(GEN)ctm-protocol.c
	cc -O2 -Wall -I$(GEN) -o $@ datum-ctm.c $(GEN)ctm-protocol.c $$(pkg-config --cflags --libs wayland-client)
