# █▄▄ ▀█▀
# █▄█ ░█░
#
# Why: Bluetooth from the shell over bluez's D-Bus API with busctl, no bluez-utils.
# Only `bt scan` uses python-gobject: bluez ends a discovery when its caller disconnects.
#
#   bt [ls]              known devices: MAC, P(aired) T(rusted) C(onnected), name
#   bt on | off          power the adapter
#   bt scan [secs]       discover (default 10 s), list what was heard, strongest first
#   bt pair <dev>        pair, trust, connect; within 30 s of `bt scan` (TemporaryTimeout)
#   bt con | dis <dev>   connect / disconnect; `bt dis` alone drops every connection
#   bt rm <dev>          unpair and forget
# <dev> is a MAC or a unique, case-insensitive part of the name (TAB completes names).

typeset -g BT_HCI=/org/bluez/hci0

# ---------- helpers ----------------------------------------------------------

_bt_err() { print -u2 -- "bt: $*"; return 1; }

_bt_powered() {
  [[ $(busctl get-property org.bluez $BT_HCI org.bluez.Adapter1 Powered 2>/dev/null) == 'b true' ]] ||
    _bt_err "adapter is off: bt on"
}

# _bt_devs: one device object path per line (not their sep/fd children)
_bt_devs() { busctl tree --list org.bluez 2>/dev/null | grep -E "^$BT_HCI/dev_[0-9A-F_]{17}\$"; }

# _bt_info <path>: "MAC<TAB>paired<TAB>trusted<TAB>connected<TAB>alias"
_bt_info() {
  local -a v=( ${(f)"$(busctl get-property org.bluez $1 org.bluez.Device1 Address Paired Trusted Connected Alias 2>/dev/null)"} )
  (( $#v == 5 )) || return 1
  v=( ${v#[sb] } ); v[1]=${(Q)v[1]}; v[5]=${(Q)v[5]}
  print -r -- ${(pj:\t:)v}
}

# _bt_dev <mac|name>: print the device's path; fail unless exactly one matches
_bt_dev() {
  [[ -n $1 ]] || { _bt_err "which device? (bt ls)"; return; }
  local p; local -a f hits
  for p in ${(f)"$(_bt_devs)"}; do
    f=( "${(@ps:\t:)$(_bt_info $p)}" )
    if [[ $1 =~ '^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$' ]]; then
      [[ $f[1] == ${1:u} ]] && hits+=$p
    else
      [[ ${f[5]:l} == *${1:l}* ]] && hits+=$p
    fi
  done
  if (( $#hits == 1 )); then print -r -- $hits[1]
  elif (( $#hits )); then _bt_err "'$1' matches $#hits devices; use the MAC"
  else _bt_err "no device '$1' (bt scan, then bt ls)"
  fi
}

# ---------- the command ------------------------------------------------------

bt() {
  local cmd=${1:-ls} dev p; (( $# )) && shift
  local -a f
  case $cmd in
    ls)
      _bt_powered
      for p in ${(f)"$(_bt_devs)"}; do
        f=( "${(@ps:\t:)$(_bt_info $p)}" ); (( $#f == 5 )) || continue
        printf '%s  %s%s%s  %s\n' $f[1] ${${f[2]/true/P}/false/-} \
          ${${f[3]/true/T}/false/-} ${${f[4]/true/C}/false/-} $f[5]
      done ;;
    on|off)
      busctl set-property org.bluez $BT_HCI org.bluez.Adapter1 Powered b ${${cmd/on/true}/off/false} ;;
    scan)
      _bt_powered || return
      python3 - ${1:-10} $BT_HCI <<'EOF'
import sys, time
try:
    from gi.repository import Gio, GLib
except ImportError:
    sys.exit("bt: scan needs python-gobject")
secs, hci = float(sys.argv[1]), sys.argv[2]
bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
def call(path, iface, method):
    return bus.call_sync("org.bluez", path, iface, method, None, None,
                         Gio.DBusCallFlags.NONE, -1, None)
try:
    call(hci, "org.bluez.Adapter1", "StartDiscovery")
    print(f"scanning {secs:g} s ...", file=sys.stderr)
    time.sleep(secs)
    # read before stopping: bluez clears RSSI when discovery ends
    objs = call("/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects").unpack()[0]
    call(hci, "org.bluez.Adapter1", "StopDiscovery")
except GLib.Error as e:
    sys.exit(f"bt: {e.message}")
seen = [d for p, i in objs.items() if p.startswith(hci + "/")
        and (d := i.get("org.bluez.Device1")) and "RSSI" in d]
for d in sorted(seen, key=lambda d: -d["RSSI"]):
    flag = "P" if d.get("Paired") else "-"
    print(f'{d["Address"]}  {d["RSSI"]:>4} dBm  {flag}  {d.get("Alias", "?")}')
EOF
      ;;
    pair)
      _bt_powered && dev=$(_bt_dev "$1") || return
      if [[ $(busctl get-property org.bluez $dev org.bluez.Device1 Paired) != 'b true' ]]; then
        busctl --timeout=60 call org.bluez $dev org.bluez.Device1 Pair || return
      fi
      busctl set-property org.bluez $dev org.bluez.Device1 Trusted b true &&
        busctl --timeout=30 call org.bluez $dev org.bluez.Device1 Connect ;;
    con)
      _bt_powered && dev=$(_bt_dev "$1") || return
      busctl --timeout=30 call org.bluez $dev org.bluez.Device1 Connect ;;
    dis)
      if [[ -n $1 ]]; then
        dev=$(_bt_dev "$1") && busctl call org.bluez $dev org.bluez.Device1 Disconnect
      else
        for p in ${(f)"$(_bt_devs)"}; do
          [[ $(busctl get-property org.bluez $p org.bluez.Device1 Connected) == 'b true' ]] &&
            busctl call org.bluez $p org.bluez.Device1 Disconnect
        done; true
      fi ;;
    rm)
      dev=$(_bt_dev "$1") && busctl call org.bluez $BT_HCI org.bluez.Adapter1 RemoveDevice o $dev ;;
    *) _bt_err "unknown '$cmd': ls on off scan pair con dis rm" ;;
  esac
}

# ---------- completion -------------------------------------------------------

_bt() {
  if (( CURRENT == 2 )); then
    local -a cmds=( 'ls:known devices' 'on:power on' 'off:power off' 'scan:discover devices'
      'pair:pair, trust, connect' 'con:connect' 'dis:disconnect' 'rm:unpair and forget' )
    _describe command cmds
  elif (( CURRENT == 3 )) && [[ $words[2] == (pair|con|dis|rm) ]]; then
    local p; local -a f devs
    for p in ${(f)"$(_bt_devs)"}; do
      f=( "${(@ps:\t:)$(_bt_info $p)}" ); (( $#f == 5 )) && devs+=( "${f[5]//:/\\:}:$f[1]" )
    done
    _describe device devs
  fi
}
compdef _bt bt
