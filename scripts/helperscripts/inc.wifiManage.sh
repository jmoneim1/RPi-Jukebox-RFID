# List and remove saved WiFi networks (used by the web app).
# Adding a network: add_wireless_network in inc.networkHelper.sh
source "$(dirname "${BASH_SOURCE[0]}")/inc.networkHelper.sh"

# prints one line per network: SSID <TAB> priority
list_wireless_networks() {
    if [[ $(is_dhcpcd_enabled) == true ]]; then
        sudo python3 - "$WPA_CONF" <<'PY'
import re, sys
txt = open(sys.argv[1]).read()
def ssid_of(blk):
    m = re.search(r'^\s*ssid=(?:"(.*)"|([0-9A-Fa-f]+))\s*$', blk, re.M)
    if not m:
        return None
    if m.group(1) is not None:
        return m.group(1)
    try:
        return bytes.fromhex(m.group(2)).decode('utf-8', 'replace')
    except ValueError:
        return m.group(2)
for blk in re.findall(r'network=\{(.*?)^\}', txt, re.M | re.S):
    s = ssid_of(blk)
    if s:
        p = re.search(r'^\s*priority=(\d+)', blk, re.M)
        print("%s\t%s" % (s, p.group(1) if p else 0))
PY
    fi
    if [[ $(is_NetworkManager_enabled) == true ]]; then
        nmcli -g UUID,TYPE connection show | grep -F "wireless" | cut -d : -f 1 | while read -r uuid; do
            printf '%s\t%s\n' "$(nmcli -g 802-11-wireless.ssid connection show "$uuid")" \
                              "$(nmcli -g connection.autoconnect-priority connection show "$uuid")"
        done
    fi
}

# remove one network by SSID
remove_wireless_network() {
    local ssid="$1"
    if [[ $(is_dhcpcd_enabled) == true ]]; then
        sudo python3 - "$WPA_CONF" "$ssid" <<'PY'
import re, sys
path, target = sys.argv[1], sys.argv[2]
txt = open(path).read()
def ssid_of(blk):
    m = re.search(r'^\s*ssid=(?:"(.*)"|([0-9A-Fa-f]+))\s*$', blk, re.M)
    if not m:
        return None
    if m.group(1) is not None:
        return m.group(1)
    try:
        return bytes.fromhex(m.group(2)).decode('utf-8', 'replace')
    except ValueError:
        return m.group(2)
new = re.sub(r'network=\{.*?^\}[ \t]*\n?',
             lambda m: '' if ssid_of(m.group(0)) == target else m.group(0),
             txt, flags=re.M | re.S)
open(path, 'w').write(new)
PY
    fi
    if [[ $(is_NetworkManager_enabled) == true ]]; then
        nmcli -g UUID,TYPE connection show | grep -F "wireless" | cut -d : -f 1 | while read -r uuid; do
            if [ "$(nmcli -g 802-11-wireless.ssid connection show "$uuid")" == "$ssid" ]; then
                sudo nmcli connection delete "$uuid"
            fi
        done
    fi
}
