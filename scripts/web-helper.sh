#!/bin/bash
# The only command the web app may run as root (see phoniebox-web.sudoers).
# Every argument is checked here. WiFi data comes on stdin, not as arguments.
# Exit codes: 64 = not allowed, 65 = failed (the message is on stdout)
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR" || exit 65

deny() { echo "Not allowed"; exit 64; }
die()  { echo "$1"; exit 65; }
num()    { [[ "$1" =~ ^[0-9]{1,3}$ ]] || deny; }
mac()    { [[ "$1" =~ ^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$ ]] || deny; }
folder() { [[ -n "$1" && "$1" != /* && "/$1/" != */../* && "$1" != *$'\n'* ]] || deny; }
# start and do not wait
later()  { setsid "$@" </dev/null >/dev/null 2>&1 & }
bt()     { timeout 10 bluetoothctl "$@"; }

case "$1" in
    player)   # player COMMAND [VALUE]
        case "$2" in
            playerpause|playerplay|playernext|playerprev|playerstop|mute) ./playout_controls.sh -c="$2" ;;
            playerrepeat) [[ "$3" =~ ^(off|playlist|single)$ ]] || deny; ./playout_controls.sh -c="$2" -v="$3" ;;
            playerseek)   [[ "$3" =~ ^[+-]?[0-9]{1,6}$ ]] || deny; ./playout_controls.sh -c="$2" -v="$3" ;;
            setmaxvolume|setstartupvolume|setbootvolume|setvolstep|setidletime|playerstopafter|shutdownafter|shutdownvolumereduction)
                num "$3"; ./playout_controls.sh -c="$2" -v="$3" ;;
            *) deny ;;
        esac ;;
    play)     # play FOLDER [recursive]
        folder "$2"
        if [ "$3" == "recursive" ]; then ./rfid_trigger_play.sh -d="$2" -v=recursive
        else ./rfid_trigger_play.sh -d="$2"; fi ;;
    folderopt)   # folderopt resume|shuffle|single on|off FOLDER
        folder "$4"
        case "$2:$3" in
            resume:on)   ./resume_play.sh  -c=enableresume   -d="$4" ;;
            resume:off)  ./resume_play.sh  -c=disableresume  -d="$4" ;;
            shuffle:on)  ./shuffle_play.sh -c=enableshuffle  -d="$4" ;;
            shuffle:off) ./shuffle_play.sh -c=disableshuffle -d="$4" ;;
            single:on)   ./single_play.sh  -c=singleenable   -d="$4" ;;
            single:off)  ./single_play.sh  -c=singledisable  -d="$4" ;;
            *) deny ;;
        esac ;;
    globalconf)   bash ./inc.writeGlobalConfig.sh ;;
    clearmute)    rm -f ../settings/Audio_Volume_Level ;;
    carddelete)   [[ "$2" =~ ^[0-9A-Za-z_-]{1,40}$ ]] || deny; rm -f "../shared/shortcuts/$2" ;;
    scan)         later ./playout_controls.sh -c=scan ;;
    shutdown|reboot) later ./playout_controls.sh -c="$1" ;;
    restartrfid)  systemctl --no-block restart phoniebox-rfid-reader.service ;;

    atq)          [[ "$2" =~ ^[stqi]$ ]] || deny; atq -q "$2" ;;
    temp)         vcgencmd measure_temp ;;
    throttled)    vcgencmd get_throttled ;;
    ssid)         iwgetid -r ;;

    wifilist|wifiadd|wifiremove)
        . ./helperscripts/inc.wifiManage.sh
        saved() { list_wireless_networks | cut -f 1 | grep -qxF -- "$ssid"; }
        case "$1" in
            wifilist) list_wireless_networks ;;
            wifiadd)    # stdin: SSID, password, priority
                IFS= read -r ssid; IFS= read -r pass; IFS= read -r prio
                num "$prio"
                [ -n "$ssid" ] && [ ${#pass} -ge 8 ] && [ ${#pass} -le 63 ] || deny
                saved && die "Already saved. Remove it first."
                add_wireless_network wlan0 "$ssid" "$pass" "$prio" >/dev/null
                saved || die "Network was not saved"
                wpa_cli -i wlan0 reconfigure >/dev/null ;;
            wifiremove)   # stdin: SSID
                IFS= read -r ssid
                [ -n "$ssid" ] || deny
                saved || die "Network not found"
                remove_wireless_network "$ssid" >/dev/null
                saved && die "Network was not removed"
                wpa_cli -i wlan0 reconfigure >/dev/null
                true ;;
        esac ;;

    btstart)  /usr/local/bin/bt-pairing.sh start ;;
    btstop)   /usr/local/bin/bt-pairing.sh stop ;;
    btstatus) /usr/local/bin/bt-pairing.sh status ;;
    btlist)   bt paired-devices ;;
    btinfo)   mac "$2"; bt info "$2" ;;
    btforget) mac "$2"; bt remove "$2" ;;
    *) deny ;;
esac
