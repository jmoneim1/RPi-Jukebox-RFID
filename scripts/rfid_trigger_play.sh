#!/bin/bash
# Plays an audio folder or runs a control command.
# Usage:
#   ./rfid_trigger_play.sh --cardid=1234567890
#   ./rfid_trigger_play.sh --dir='foldername' [-v=recursive]
# Control cards are set in settings/rfid_trigger_play.conf

NOW=`date +%Y-%m-%d.%H:%M:%S`
PATHDATA="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
LOG="$PATHDATA/../logs/debug.log"

. "$PATHDATA/../settings/debugLogging.conf"
dbg() {
    if [ "${DEBUG_rfid_trigger_play_sh}" == "TRUE" ]; then echo "$1" >> "$LOG"; fi
}
dbg "########### SCRIPT rfid_trigger_play.sh ($NOW) ##"

# card config: create from sample if missing
if [ ! -f "$PATHDATA/../settings/rfid_trigger_play.conf" ]; then
    cp "$PATHDATA/../settings/rfid_trigger_play.conf.sample" "$PATHDATA/../settings/rfid_trigger_play.conf"
    sudo chown -R pi:www-data "$PATHDATA/../settings/rfid_trigger_play.conf"
    sudo chmod -R 775 "$PATHDATA/../settings/rfid_trigger_play.conf"
fi
# global config: create if missing
if [ ! -f "$PATHDATA/../settings/global.conf" ]; then
    . "$PATHDATA/inc.writeGlobalConfig.sh"
fi
. "$PATHDATA/../settings/global.conf"
. "$PATHDATA/../settings/rfid_trigger_play.conf"
. "$PATHDATA/inc.readArgsFromCommandLine.sh"

pc() { "$PATHDATA/playout_controls.sh" "$@"; }

##################################################################
# Card ID given: control command, or look up the audio folder

if [ "$CARDID" ]; then
    echo "Card ID '$CARDID' was used at '$NOW'." > "$PATHDATA/../shared/latestID.txt"
    echo "$CARDID" > "$PATHDATA/../settings/Latest_RFID"
    dbg "Card ID '$CARDID' was used"

    case $CARDID in
        $CMDSHUFFLE)     pc -c=playershuffle ;;
        $CMDMAXVOL30)    pc -c=setmaxvolume -v=30 ;;
        $CMDMAXVOL50)    pc -c=setmaxvolume -v=50 ;;
        $CMDMAXVOL75)    pc -c=setmaxvolume -v=75 ;;
        $CMDMAXVOL80)    pc -c=setmaxvolume -v=80 ;;
        $CMDMAXVOL85)    pc -c=setmaxvolume -v=85 ;;
        $CMDMAXVOL90)    pc -c=setmaxvolume -v=90 ;;
        $CMDMAXVOL95)    pc -c=setmaxvolume -v=95 ;;
        $CMDMAXVOL100)   pc -c=setmaxvolume -v=100 ;;
        $CMDMUTE)        pc -c=mute ;;
        $CMDVOL30)       pc -c=setvolume -v=30 ;;
        $CMDVOL50)       pc -c=setvolume -v=50 ;;
        $CMDVOL75)       pc -c=setvolume -v=75 ;;
        $CMDVOL80)       pc -c=setvolume -v=80 ;;
        $CMDVOL85)       pc -c=setvolume -v=85 ;;
        $CMDVOL90)       pc -c=setvolume -v=90 ;;
        $CMDVOL95)       pc -c=setvolume -v=95 ;;
        $CMDVOL100)      pc -c=setvolume -v=100 ;;
        $CMDVOLUP)       pc -c=volumeup ;;
        $CMDVOLDOWN)     pc -c=volumedown ;;
        $CMDSTOP)        pc -c=playerstop ;;
        $CMDSHUTDOWN)    pc -c=shutdown ;;
        $CMDREBOOT)      pc -c=reboot ;;
        $CMDNEXT)        pc -c=playernext ;;
        $CMDPREV)        pc -c=playerprev ;;
        $CMDRANDCARD)    pc -c=randomcard ;;
        $CMDRANDFOLD)    pc -c=randomfolder ;;
        $CMDRANDTRACK)   pc -c=randomtrack ;;
        $CMDREWIND)      pc -c=playerrewind ;;
        $CMDSEEKFORW)    pc -c=playerseek -v=+15 ;;
        $CMDSEEKBACK)    pc -c=playerseek -v=-15 ;;
        $CMDPAUSE)       pc -c=playerpause ;;
        $CMDPLAY)        pc -c=playerplay ;;
        $STOPAFTER5)     pc -c=playerstopafter -v=5 ;;
        $STOPAFTER15)    pc -c=playerstopafter -v=15 ;;
        $STOPAFTER30)    pc -c=playerstopafter -v=30 ;;
        $STOPAFTER60)    pc -c=playerstopafter -v=60 ;;
        $STOPAFTER120)   pc -c=playerstopafter -v=120 ;;
        $STOPAFTER180)   pc -c=playerstopafter -v=180 ;;
        $STOPAFTER240)   pc -c=playerstopafter -v=240 ;;
        $SHUTDOWNAFTER5)   pc -c=shutdownafter -v=5 ;;
        $SHUTDOWNAFTER15)  pc -c=shutdownafter -v=15 ;;
        $SHUTDOWNAFTER30)  pc -c=shutdownafter -v=30 ;;
        $SHUTDOWNAFTER60)  pc -c=shutdownafter -v=60 ;;
        $SHUTDOWNAFTER120) pc -c=shutdownafter -v=120 ;;
        $SHUTDOWNAFTER180) pc -c=shutdownafter -v=180 ;;
        $SHUTDOWNAFTER240) pc -c=shutdownafter -v=240 ;;
        $SHUTDOWNVOLUMEREDUCTION10)  pc -c=shutdownvolumereduction -v=10 ;;
        $SHUTDOWNVOLUMEREDUCTION15)  pc -c=shutdownvolumereduction -v=15 ;;
        $SHUTDOWNVOLUMEREDUCTION30)  pc -c=shutdownvolumereduction -v=30 ;;
        $SHUTDOWNVOLUMEREDUCTION60)  pc -c=shutdownvolumereduction -v=60 ;;
        $SHUTDOWNVOLUMEREDUCTION120) pc -c=shutdownvolumereduction -v=120 ;;
        $SHUTDOWNVOLUMEREDUCTION180) pc -c=shutdownvolumereduction -v=180 ;;
        $SHUTDOWNVOLUMEREDUCTION240) pc -c=shutdownvolumereduction -v=240 ;;
        $ENABLEWIFI)     pc -c=enablewifi ;;
        $DISABLEWIFI)    pc -c=disablewifi ;;
        $TOGGLEWIFI)     pc -c=togglewifi ;;
        $CMDPLAYCUSTOMPLS) pc -c=playlistaddplay -v="PhonieCustomPLS" -d="PhonieCustomPLS" ;;
        *)
            # Not a control card: look for the folder name in 'shortcuts'
            if [ -f "$PATHDATA/../shared/shortcuts/$CARDID" ]; then
                FOLDER=`cat "$PATHDATA/../shared/shortcuts/$CARDID"`
                echo "This ID has been used before." >> "$PATHDATA/../shared/latestID.txt"
            else
                # first use: create a shortcut that points to a folder of the same name
                echo "$CARDID" > "$PATHDATA/../shared/shortcuts/$CARDID"
                FOLDER=$CARDID
                echo "This ID was used for the first time." >> "$PATHDATA/../shared/latestID.txt"
            fi
            echo "The shortcut points to audiofolder '$FOLDER'." >> "$PATHDATA/../shared/latestID.txt"
            dbg "The shortcut points to audiofolder '$FOLDER'."
            ;;
    esac
fi

##############################################################
# We now have a folder name (from the card or from -d=)

dbg "# Attempting to play: $AUDIOFOLDERSPATH/$FOLDER (VALUE: $VALUE)"

if [ -z "$FOLDER" ]; then
    dbg "var FOLDER empty"
    exit 0
fi
if [ ! -d "${AUDIOFOLDERSPATH}/${FOLDER}" ]; then
    dbg "Path not found $AUDIOFOLDERSPATH/$FOLDER"
    exit 0
fi

# first play of this folder: create a default folder.conf
if [ ! -f "${AUDIOFOLDERSPATH}/${FOLDER}/folder.conf" ]; then
    . "$PATHDATA/inc.writeFolderConfig.sh" -c=createDefaultFolderConf -d="${FOLDER}"
fi

LASTPLAYLIST=$(cat "$PATHDATA/../settings/Latest_Playlist_Played")

# Playlist: subfolder slashes become " % ", recursive adds a suffix
if [ "$VALUE" == "recursive" ]; then
    PLAYLISTNAME="${FOLDER//\//\ %\ }-%RCRSV%"
    PLAYLISTPATH="${PLAYLISTSFOLDERPATH}/${PLAYLISTNAME}.m3u"
    "$PATHDATA/playlist_recursive_by_folder.php" --folder "${FOLDER}" --list 'recursive' > "${PLAYLISTPATH}"
else
    PLAYLISTNAME="${FOLDER//\//\ %\ }"
    PLAYLISTPATH="${PLAYLISTSFOLDERPATH}/${PLAYLISTNAME}.m3u"
    "$PATHDATA/playlist_recursive_by_folder.php" --folder "${FOLDER}" > "${PLAYLISTPATH}"
fi
dbg "  SECONDSWIPE: ${SECONDSWIPE}  PLAYLISTNAME: ${PLAYLISTNAME}  LASTPLAYLIST: ${LASTPLAYLIST}"

# yes = play the playlist from the start. Changed below on a second swipe.
PLAYPLAYLIST=yes

if [ "$LASTPLAYLIST" == "$PLAYLISTNAME" ]; then
    dbg "  Second swipe"
    PLLENGTH=$(mpd_len=$(echo -e "status\nclose" | nc -w 1 localhost 6600 | grep -o -P '(?<=playlistlength: ).*'); echo "${mpd_len:-0}")
    if [ "$PLLENGTH" -eq 0 ]; then
        # empty playlist (after a reboot): play it no matter what
        dbg "  Take second swipe as first swipe after boot"
    elif [ "$SECONDSWIPE" == "PAUSE" ]; then
        PLAYPLAYLIST=no
        STATE=$(echo -e "status\nclose" | nc -w 1 localhost 6600 | grep -o -P '(?<=state: ).*')
        if [ "$STATE" == "play" ]; then
            pc -c=playerpause &>/dev/null
        else
            pc -c=playerplay &>/dev/null
        fi
    elif [ "$SECONDSWIPE" == "PLAY" ]; then
        PLAYPLAYLIST=no
        pc -c=playerplay &>/dev/null
    elif [ "$SECONDSWIPE" == "NOAUDIOPLAY" ]; then
        PLAYPLAYLIST=no
        # playlist finished: the swipe counts as a first swipe
        currentSong=`mpc current`
        if [[ -z "$currentSong" ]]; then PLAYPLAYLIST=yes; fi
    elif [ "$SECONDSWIPE" == "SKIPNEXT" ]; then
        PLAYPLAYLIST=skipnext
    fi
fi

if [ "$PLAYPLAYLIST" == "yes" ]; then
    # save the position of the current list, then load and play the new one
    pc -c=playerstop
    pc -c=playlistaddplay -v="${PLAYLISTNAME}" -d="${FOLDER}"
    echo "${PLAYLISTNAME}" > "$PATHDATA/../settings/Latest_Playlist_Played"
    sudo chown pi:www-data "$PATHDATA/../settings/Latest_Playlist_Played"
    sudo chmod 777 "$PATHDATA/../settings/Latest_Playlist_Played"
elif [ "$PLAYPLAYLIST" == "skipnext" ]; then
    pc -c=playernext
fi
