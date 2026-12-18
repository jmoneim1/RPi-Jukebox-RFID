#!/bin/bash
# Pairing mode for 3 minutes. Phone sees "Phoniebox".
# Usage: bt-pairing.sh start | stop | status
# Run as root (the web app calls it with sudo).
SECS=180
PIDFILE=/run/bt-pairing.pid

pairing_loop() {
    bluetoothctl pairable on >/dev/null
    bluetoothctl discoverable on >/dev/null
    timeout $SECS bt-agent -c NoInputNoOutput >/dev/null 2>&1 &
    end=$((SECONDS + SECS))
    while [ $SECONDS -lt $end ]; do
        # trust new phones so they reconnect on their own
        bluetoothctl devices Paired | awk '{print $2}' | while read -r mac; do
            bluetoothctl trust "$mac" >/dev/null
        done
        sleep 2
    done
    stop_pairing
}

stop_pairing() {
    pkill -x bt-agent 2>/dev/null
    bluetoothctl discoverable off >/dev/null
    bluetoothctl pairable off >/dev/null
    rm -f $PIDFILE
}

case "$1" in
    start)
        if [ -f $PIDFILE ] && kill -0 "$(cat $PIDFILE)" 2>/dev/null; then
            echo "already on"; exit 0
        fi
        nohup "$0" _loop >/dev/null 2>&1 &
        echo $! > $PIDFILE
        echo "on for $SECS s"
        ;;
    _loop) pairing_loop ;;
    stop)
        [ -f $PIDFILE ] && kill "$(cat $PIDFILE)" 2>/dev/null
        stop_pairing
        echo "off"
        ;;
    status)
        if [ -f $PIDFILE ] && kill -0 "$(cat $PIDFILE)" 2>/dev/null; then echo on; else echo off; fi
        ;;
    *) echo "Usage: $0 start|stop|status"; exit 1 ;;
esac
