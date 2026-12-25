#!/bin/sh
# Rebuild the UI sounds in shell/sounds/ (mono, 48 kHz, 16 bit). Pure tones
# with fast decay, like a machine's switch: tick, confirm (two rising ticks),
# error (two low pulses).
set -e
cd "$(dirname "$0")/../shell/sounds"
gen() { ffmpeg -loglevel error -y -f lavfi -i "aevalsrc='$2':s=48000:d=$3" -ac 1 -c:a pcm_s16le "$1.wav"; }
gen tick    '0.35*sin(2*PI*2400*t)*exp(-t*400)' 0.03
gen confirm '0.3*(sin(2*PI*1320*t)*exp(-t*90)*lt(t,0.07)+sin(2*PI*1980*(t-0.07))*exp(-(t-0.07)*60)*gte(t,0.07))' 0.16
gen error   '0.3*sin(2*PI*220*t)*(lt(t,0.07)+gte(t,0.11)*lt(t,0.18))*(1-exp(-t*300))' 0.2
