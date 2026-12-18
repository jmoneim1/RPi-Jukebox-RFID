#!/bin/bash
# Whichever source starts last wins: phone <-> MPD
prev_bt=false
prev_mpd=false
while true; do
  bt=false
  if bluealsactl list-pcms 2>/dev/null | while read p; do bluealsactl info "$p" 2>/dev/null; done | grep -q "Running: true"; then
    bt=true
  fi
  mpd=false
  if mpc status 2>/dev/null | grep -q '^\[playing\]'; then
    mpd=true
  fi

  if [ "$bt" = true ] && [ "$prev_bt" = false ]; then
    # Phone started: pause MPD
    mpc pause >/dev/null 2>&1
    mpd=false
  elif [ "$mpd" = true ] && [ "$prev_mpd" = false ] && [ "$bt" = true ]; then
    # MPD started while phone plays: pause phone
    P=$(busctl --system tree org.bluez --list 2>/dev/null | grep -m1 '/player[0-9]*$')
    [ -n "$P" ] && busctl --system call org.bluez "$P" org.bluez.MediaPlayer1 Pause >/dev/null 2>&1
  fi

  prev_bt=$bt
  prev_mpd=$mpd
  sleep 1
done
