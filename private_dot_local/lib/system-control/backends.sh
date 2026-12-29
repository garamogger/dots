#!/usr/bin/env bash
# Shared System Control backends. UI-agnostic: used by CLI, Walker/Lua and Waybar.
# Entry lines are TSV: text<TAB>subtext<TAB>action-key<TAB>optional-preview

SC_LIB_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/system-control"
SC_LOG="$SC_LIB_DIR/system-control.log"
WALLPAPER_DIR="${XDG_PICTURES_DIR:-$HOME/Pictures}/Wallpapers"

sc_log() {
  mkdir -p "$SC_LIB_DIR" 2>/dev/null || true
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$SC_LOG" 2>/dev/null || true
}

sc_have() { command -v "$1" >/dev/null 2>&1; }

sc_notify() {
  if sc_have notify-send; then
    notify-send -a "System Control" "$@" >/dev/null 2>&1 || true
  fi
}

sc_emit() {
  local text="${1:-}" sub="${2:-}" action="${3:-noop}" preview="${4:-}"
  text=${text//$'\t'/ }
  text=${text//$'\n'/ }
  sub=${sub//$'\t'/ }
  sub=${sub//$'\n'/ }
  printf '%s\t%s\t%s\t%s\n' "$text" "$sub" "$action" "$preview"
}

sc_fail() {
  sc_log "ERROR: $*"
  sc_notify -u normal "System Control" "$*"
  return 1
}

sc_wpctl_volume() {
  wpctl get-volume "$1" 2>/dev/null | awk '{printf "%d", $2 * 100}'
}

sc_wpctl_muted() {
  wpctl get-volume "$1" 2>/dev/null | grep -q MUTED && printf 'muted'
}

sc_wpctl_section() {
  local section="$1"
  wpctl status 2>/dev/null | awk -v section="$section" '
    $0 ~ "^[[:space:]]*[├└]─[[:space:]]*" section ":" { in_section = 1; next }
    in_section && $0 ~ /^[[:space:]]*[├└]─/ { exit }
    in_section && match($0, /[0-9]+\./) {
      id = substr($0, RSTART, RLENGTH - 1)
      name = $0
      sub(/^.*[0-9]+\. /, "", name)
      sub(/ \[vol:.*$/, "", name)
      if ($0 ~ /\*/) name = name " (default)"
      printf "%s\t%s\n", id, name
    }
  '
}

sc_audio_entries() {
  local sink_vol source_vol sink_mute source_mute id name
  if ! sc_have wpctl; then
    sc_emit "wpctl not available" "Install wireplumber" noop
    return
  fi

  sink_vol=$(sc_wpctl_volume @DEFAULT_AUDIO_SINK@)
  source_vol=$(sc_wpctl_volume @DEFAULT_AUDIO_SOURCE@)
  sink_mute=$(sc_wpctl_muted @DEFAULT_AUDIO_SINK@)
  source_mute=$(sc_wpctl_muted @DEFAULT_AUDIO_SOURCE@)

  sc_emit "Output: ${sink_vol:-?}%${sink_mute:+ (muted)}" "Default output" noop
  sc_emit "Output volume +5%" "" "volume-up"
  sc_emit "Output volume -5%" "" "volume-down"
  sc_emit "Toggle output mute" "" "mute-output"

  sc_emit "Input: ${source_vol:-?}%${source_mute:+ (muted)}" "Default input" noop
  sc_emit "Input volume +5%" "" "volume-in-up"
  sc_emit "Input volume -5%" "" "volume-in-down"
  sc_emit "Toggle input mute" "" "mute-input"

  while IFS=$'\t' read -r id name; do
    [ -n "$id" ] && sc_emit "Output device: $name" "Set as default output" "set-sink:$id"
  done < <(sc_wpctl_section Sinks)

  while IFS=$'\t' read -r id name; do
    [ -n "$id" ] && sc_emit "Input device: $name" "Set as default input" "set-source:$id"
  done < <(sc_wpctl_section Sources)
}

sc_osd() {
  if [ -x "$HOME/.local/bin/swayosd-client" ]; then
    "$HOME/.local/bin/swayosd-client" "$@"
  elif sc_have swayosd-client; then
    swayosd-client "$@"
  else
    return 127
  fi
}

sc_osd_running() {
  pgrep -x swayosd-server >/dev/null 2>&1
}

sc_osd_notify() {
  if [ -x "$HOME/.local/bin/swayosd-notify" ]; then
    "$HOME/.local/bin/swayosd-notify" "$@" >/dev/null 2>&1 || true
  fi
}

sc_show_brightness_osd() {
  local pct ratio
  sc_osd_running || return 0
  pct=$(sc_brightness)
  [ -n "$pct" ] || return 0
  ratio=$(awk -v p="${pct%\%}" 'BEGIN { printf "%.2f", p / 100 }')
  sc_osd --custom-message "Brightness" --custom-progress "$ratio" --custom-progress-text "$pct" --custom-icon "display-brightness-symbolic" --duration 1200 >/dev/null 2>&1 &
}

sc_audio_action() {
  local key="$1"
  case "$key" in
    volume-up)
      if sc_osd_running && sc_osd --output-volume raise >/dev/null 2>&1; then :
      else wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ >/dev/null 2>&1 || sc_fail "Could not raise output volume"; fi
      ;;
    volume-down)
      if sc_osd_running && sc_osd --output-volume lower >/dev/null 2>&1; then :
      else wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- >/dev/null 2>&1 || sc_fail "Could not lower output volume"; fi
      ;;
    mute-output)
      if sc_osd_running && sc_osd --output-volume mute-toggle >/dev/null 2>&1; then :
      else wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle >/dev/null 2>&1 || sc_fail "Could not toggle output mute"; fi
      ;;
    volume-in-up)
      if sc_osd_running && sc_osd --input-volume raise >/dev/null 2>&1; then :
      else wpctl set-volume -l 1 @DEFAULT_AUDIO_SOURCE@ 5%+ >/dev/null 2>&1 || sc_fail "Could not raise input volume"; fi
      ;;
    volume-in-down)
      if sc_osd_running && sc_osd --input-volume lower >/dev/null 2>&1; then :
      else wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%- >/dev/null 2>&1 || sc_fail "Could not lower input volume"; fi
      ;;
    mute-input)
      if sc_osd_running && sc_osd --input-volume mute-toggle >/dev/null 2>&1; then :
      else wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle >/dev/null 2>&1 || sc_fail "Could not toggle input mute"; fi
      ;;
    set-sink:*) wpctl set-default "${key#set-sink:}" >/dev/null 2>&1 || sc_fail "Could not set default output" ;;
    set-source:*) wpctl set-default "${key#set-source:}" >/dev/null 2>&1 || sc_fail "Could not set default input" ;;
    *) sc_fail "Unknown audio action: $key" ;;
  esac
}

sc_backlight_device() {
  if [ -d /sys/class/backlight/intel_backlight ]; then
    printf '%s\n' intel_backlight
  else
    brightnessctl -m 2>/dev/null | awk -F, 'NR == 1 { print $1 }'
  fi
}

sc_brightness() {
  local dev
  dev=$(sc_backlight_device)
  if [ -n "$dev" ]; then
    brightnessctl -m -d "$dev" 2>/dev/null | awk -F, 'NR == 1 { print $4 }'
  else
    brightnessctl -m 2>/dev/null | awk -F, 'NR == 1 { print $4 }'
  fi
}

sc_display_entries() {
  local dev pct
  if ! sc_have brightnessctl; then
    sc_emit "brightnessctl not available" "Install brightnessctl" noop
    return
  fi
  dev=$(sc_backlight_device)
  pct=$(sc_brightness)
  sc_emit "Brightness: ${pct:-?}" "${dev:-no backlight}" noop
  sc_emit "Brightness +5%" "" "brightness-up"
  sc_emit "Brightness -5%" "" "brightness-down"
  sc_emit "Brightness +10%" "" "brightness-up10"
  sc_emit "Brightness -10%" "" "brightness-down10"
  sc_emit "Brightness 50%" "" "brightness-50"
  sc_emit "Brightness 100%" "" "brightness-100"
}

sc_display_action() {
  local key="$1" dev
  local -a devargs=()
  dev=$(sc_backlight_device)
  [ -n "$dev" ] && devargs=(-d "$dev")
  case "$key" in
    brightness-up)
      if sc_osd_running && "$HOME/.local/bin/swayosd-brightness" raise >/dev/null 2>&1; then :
      else brightnessctl "${devargs[@]}" set 5%+ >/dev/null 2>&1 || sc_fail "Could not raise brightness"; fi
      ;;
    brightness-down)
      if sc_osd_running && "$HOME/.local/bin/swayosd-brightness" lower >/dev/null 2>&1; then :
      else brightnessctl "${devargs[@]}" set 5%- >/dev/null 2>&1 || sc_fail "Could not lower brightness"; fi
      ;;
    brightness-up10)
      if sc_osd_running && "$HOME/.local/bin/swayosd-brightness" +10 >/dev/null 2>&1; then :
      else brightnessctl "${devargs[@]}" set 10%+ >/dev/null 2>&1 || sc_fail "Could not raise brightness"; fi
      ;;
    brightness-down10)
      if sc_osd_running && "$HOME/.local/bin/swayosd-brightness" -10 >/dev/null 2>&1; then :
      else brightnessctl "${devargs[@]}" set 10%- >/dev/null 2>&1 || sc_fail "Could not lower brightness"; fi
      ;;
    brightness-50)
      brightnessctl "${devargs[@]}" set 50% >/dev/null 2>&1 || sc_fail "Could not set brightness"
      sc_show_brightness_osd
      ;;
    brightness-100)
      brightnessctl "${devargs[@]}" set 100% >/dev/null 2>&1 || sc_fail "Could not set brightness"
      sc_show_brightness_osd
      ;;
    *) sc_fail "Unknown display action: $key" ;;
  esac
}

sc_wifi_iface() {
  nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2 == "wifi" { print $1; exit }'
}

sc_network_entries() {
  local radio active iface
  if ! sc_have nmcli; then
    sc_emit "NetworkManager unavailable" "nmcli not installed" noop
    return
  fi

  radio=$(nmcli radio wifi 2>/dev/null || printf 'unknown')
  sc_emit "Wi-Fi: $radio" "Toggle Wi-Fi radio" "wifi-toggle"
  sc_emit "Rescan Wi-Fi networks" "" "wifi-rescan"
  sc_emit "Network details" "Interfaces, IP addresses and DNS" "network-info"

  iface=$(sc_wifi_iface)
  active=$(nmcli -t -f GENERAL.CONNECTION device show "$iface" 2>/dev/null | sed 's/^GENERAL.CONNECTION://')
  if [ -n "$active" ] && [ "$active" != "--" ]; then
    sc_emit "Disconnect: $active" "Current Wi-Fi connection" "wifi-disconnect"
  fi

  local found=0 line text sub action
  while IFS=$'\t' read -r text sub action; do
    [ -n "$text" ] || continue
    found=1
    sc_emit "$text" "$sub" "$action"
  done < <(nmcli -g SSID,SIGNAL,SECURITY,IN-USE device wifi list 2>/dev/null | awk -F: '
    {
      n = NF
      inuse = $n
      sec = $(n - 1)
      sig = $(n - 2)
      ssid = ""
      for (i = 1; i <= n - 3; i++) ssid = ssid (i > 1 ? ":" : "") $i
      gsub(/\\:/, ":", ssid)
      if (ssid == "" || seen[ssid]++) next
      subtext = sig "%"
      if (sec != "" && sec != "--") subtext = subtext " · " sec
      if (inuse == "*") subtext = subtext " · active"
      printf "%s\t%s\tconnect:%s\n", ssid, subtext, ssid
    }
  ')
  [ "$found" -eq 1 ] || sc_emit "No Wi-Fi networks found" "Turn Wi-Fi on or rescan" noop
}

sc_terminal_nm_connect() {
  local ssid="$1"
  if ! sc_have ghostty; then
    sc_fail "Ghostty is required to enter a Wi-Fi password"
    return 1
  fi
  sc_no_reopen
  ghostty -e bash -lc 'nmcli device wifi connect "$1" --ask; rc=$?; echo; if [ "$rc" -ne 0 ]; then read -r -p "Connection failed. Press Enter to close..."; fi' _ "$ssid" >/dev/null 2>&1 &
}

sc_network_action() {
  local key="$1" radio iface ssid newstate
  case "$key" in
    wifi-toggle)
      radio=$(nmcli radio wifi 2>/dev/null || true)
      if [ "$radio" = "enabled" ]; then
        nmcli radio wifi off >/dev/null 2>&1 || { sc_fail "Could not disable Wi-Fi"; return 1; }
        newstate="Off"
      else
        nmcli radio wifi on >/dev/null 2>&1 || { sc_fail "Could not enable Wi-Fi"; return 1; }
        newstate="On"
      fi
      if [ "$newstate" = "On" ]; then
        sc_osd_notify "Wi-Fi: On" "network-wireless-symbolic" 1500
      else
        sc_osd_notify "Wi-Fi: Off" "network-wireless-disabled-symbolic" 1500
      fi
      ;;
    wifi-rescan)
      nmcli device wifi rescan >/dev/null 2>&1 || true
      ;;
    wifi-disconnect)
      iface=$(sc_wifi_iface)
      [ -n "$iface" ] && nmcli device disconnect "$iface" >/dev/null 2>&1 || sc_fail "Could not disconnect Wi-Fi"
      ;;
    network-info)
      if sc_have ghostty; then
        sc_no_reopen
        ghostty -e bash -lc 'nmcli -p device status; echo; nmcli -p device show; echo; ip -brief address 2>/dev/null; echo; read -r -p "Press Enter to close..."' >/dev/null 2>&1 &
      else
        sc_fail "Ghostty is required to show network details"
      fi
      ;;
    connect:*)
      ssid="${key#connect:}"
      if nmcli -w 10 connection up id "$ssid" >/dev/null 2>&1; then
        sc_log "connected to Wi-Fi: $ssid"
      else
        sc_terminal_nm_connect "$ssid"
      fi
      ;;
    *) sc_fail "Unknown network action: $key" ;;
  esac
}

sc_bt_powered() {
  bluetoothctl show 2>/dev/null | awk -F': ' '/Powered:/ { print $2; exit }'
}

sc_bt_devices() {
  bluetoothctl devices 2>/dev/null
}

sc_bluetooth_entries() {
  local powered _ mac name info connected paired count=0
  if ! sc_have bluetoothctl; then
    sc_emit "bluetoothctl not available" "Install bluez-utils" noop
    return
  fi
  powered=$(sc_bt_powered)
  sc_emit "Bluetooth: ${powered:-unknown}" "Toggle adapter power" "bt-toggle"
  sc_emit "Scan for devices" "Scan for 8 seconds, then reopen this menu" "bt-scan"
  sc_emit "Disconnect all" "" "bt-disconnect-all"

  while read -r _ mac name; do
    [ -n "$mac" ] || continue
    info=$(bluetoothctl info "$mac" 2>/dev/null)
    connected="no"
    paired="no"
    grep -q 'Connected: yes' <<<"$info" && connected="yes"
    grep -q 'Paired: yes' <<<"$info" && paired="yes"
    if [ "$connected" = "yes" ]; then
      sc_emit "${name:-$mac}" "$mac · connected" "bt-disconnect:$mac"
    elif [ "$paired" = "yes" ]; then
      sc_emit "${name:-$mac}" "$mac · paired" "bt-connect:$mac"
    else
      sc_emit "${name:-$mac}" "$mac · available" "bt-pair:$mac"
    fi
    count=$((count + 1))
  done < <(sc_bt_devices)

  if [ "$count" -eq 0 ]; then
    sc_emit "No Bluetooth devices found" "Use Scan for devices" noop
  fi
}

sc_bluetooth_action() {
  local key="$1" mac powered info device_name newstate
  case "$key" in
    bt-toggle)
      powered=$(sc_bt_powered)
      if [ "$powered" = "yes" ]; then
        bluetoothctl power off >/dev/null 2>&1 || { sc_fail "Could not power off Bluetooth"; return 1; }
        newstate="Off"
      else
        bluetoothctl power on >/dev/null 2>&1 || { sc_fail "Could not power on Bluetooth"; return 1; }
        newstate="On"
      fi
      if [ "$newstate" = "On" ]; then
        sc_osd_notify "Bluetooth: On" "bluetooth-active-symbolic" 1500
      else
        sc_osd_notify "Bluetooth: Off" "bluetooth-disabled-symbolic" 1500
      fi
      ;;
    bt-scan)
      if [ "$(sc_bt_powered)" != "yes" ]; then
        bluetoothctl power on >/dev/null 2>&1 || { sc_fail "Could not power on Bluetooth"; return 1; }
      fi
      sc_no_reopen
      (
        bluetoothctl --timeout 8 scan on >/dev/null 2>&1
        sleep 0.4
        "$HOME/.local/bin/walker-menu" --reopen menus:bluetooth >/dev/null 2>&1
      ) &
      ;;
    bt-disconnect-all)
      while read -r _ mac name; do
        [ -n "$mac" ] || continue
        if bluetoothctl info "$mac" 2>/dev/null | grep -q 'Connected: yes'; then
          bluetoothctl disconnect "$mac" >/dev/null 2>&1 || true
        fi
      done < <(sc_bt_devices)
      ;;
    bt-pair:*)
      mac="${key#bt-pair:}"
      if ! bluetoothctl --agent NoInputNoOutput --timeout 20 pair "$mac" >/dev/null 2>&1; then
        sc_fail "Could not pair with $mac"
        return 1
      fi
      bluetoothctl trust "$mac" >/dev/null 2>&1 || true
      bluetoothctl connect "$mac" >/dev/null 2>&1 || sc_fail "Paired, but could not connect to $mac"
      ;;
    bt-connect:*)
      mac="${key#bt-connect:}"
      bluetoothctl connect "$mac" >/dev/null 2>&1 || sc_fail "Could not connect to $mac"
      ;;
    bt-disconnect:*)
      mac="${key#bt-disconnect:}"
      bluetoothctl disconnect "$mac" >/dev/null 2>&1 || sc_fail "Could not disconnect $mac"
      ;;
    *) sc_fail "Unknown Bluetooth action: $key" ;;
  esac
}

sc_power_profile() {
  if sc_have powerprofilesctl; then
    powerprofilesctl get 2>/dev/null
  fi
}

sc_can_hibernate() {
  grep -qw disk /sys/power/state 2>/dev/null && \
    awk '/^SwapTotal:/ { exit !($2 > 0) }' /proc/meminfo 2>/dev/null
}

sc_power_entries() {
  local current
  current=$(sc_power_profile)
  sc_emit "Power profile: ${current:-unknown}" "power-profiles-daemon" noop
  sc_emit "Power Saver" "Lower power consumption" "profile:power-saver"
  sc_emit "Balanced" "Default profile" "profile:balanced"
  sc_emit "Performance" "Maximum performance" "profile:performance"
  sc_emit "Lock" "Lock the session" "lock"
  sc_emit "Suspend" "Suspend to RAM" "suspend"
  sc_can_hibernate && sc_emit "Hibernate" "Suspend to disk" "hibernate"
  sc_emit "Reboot" "Restart the computer" "reboot"
  sc_emit "Shutdown" "Power off the computer" "poweroff"
}

sc_power_action() {
  local key="$1"
  case "$key" in
    profile:power-saver|profile:balanced|profile:performance)
      powerprofilesctl set "${key#profile:}" >/dev/null 2>&1 || sc_fail "Could not change power profile"
      ;;
    lock)
      sc_no_reopen
      if sc_have hyprlock && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        hyprlock >/dev/null 2>&1 &
      else
        loginctl lock-session >/dev/null 2>&1 || sc_fail "Could not lock session"
      fi
      ;;
    suspend) sc_no_reopen; systemctl suspend >/dev/null 2>&1 || sc_fail "Could not suspend" ;;
    hibernate) sc_no_reopen; systemctl hibernate >/dev/null 2>&1 || sc_fail "Could not hibernate" ;;
    reboot) sc_no_reopen; systemctl reboot >/dev/null 2>&1 || sc_fail "Could not reboot" ;;
    poweroff) sc_no_reopen; systemctl poweroff >/dev/null 2>&1 || sc_fail "Could not power off" ;;
    *) sc_fail "Unknown power action: $key" ;;
  esac
}

sc_notifications_entries() {
  local dnd
  if ! sc_have swaync-client; then
    sc_emit "SwayNC unavailable" "Install swaync" noop
    return
  fi
  dnd=$(swaync-client -D -sw 2>/dev/null || true)
  if [ "$dnd" = "true" ]; then dnd="on"; else dnd="off"; fi
  sc_emit "Do Not Disturb: $dnd" "Toggle Do Not Disturb" "dnd-toggle"
  sc_emit "Open notification center" "History and DND" "open-center"
  sc_emit "Clear all notifications" "Remove notification history" "clear"
}

sc_notifications_action() {
  local key="$1"
  case "$key" in
    dnd-toggle)
      if [ -x "$HOME/.local/bin/dnd-toggle" ]; then
        "$HOME/.local/bin/dnd-toggle" || sc_fail "Could not toggle Do Not Disturb"
      else
        swaync-client -d -sw >/dev/null 2>&1 || sc_fail "Could not toggle Do Not Disturb"
      fi
      ;;
    open-center) sc_no_reopen; swaync-client -t -sw >/dev/null 2>&1 || sc_fail "Could not open notification center" ;;
    clear) swaync-client -C -sw >/dev/null 2>&1 || sc_fail "Could not clear notifications" ;;
    *) sc_fail "Unknown notifications action: $key" ;;
  esac
}

sc_wallpaper_entries() {
  local has=0 file base dir
  if [ ! -x "$HOME/.local/bin/wallpaper-set" ]; then
    sc_emit "wallpaper-set not available" "Install the dotfiles helper" noop
    return
  fi
  sc_emit "Solid Catppuccin background" "No image" "apply-solid"
  if [ -d "$WALLPAPER_DIR" ]; then
    while IFS= read -r file; do
      [ -n "$file" ] || continue
      has=1
      base=$(basename "$file")
      dir=$(dirname "$file")
      sc_emit "$base" "$dir" "apply:$file" "$file"
    done < <(find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) 2>/dev/null | sort)
  fi
  [ "$has" -eq 1 ] || sc_emit "No wallpapers in $WALLPAPER_DIR" "Add PNG/JPG/WebP files there" noop
}

sc_wallpaper_action() {
  local key="$1" path
  case "$key" in
    apply-solid)
      sc_no_reopen
      "$HOME/.local/bin/wallpaper-set" solid >/dev/null 2>&1 || sc_fail "Could not apply solid background"
      ;;
    apply:*)
      path="${key#apply:}"
      sc_no_reopen
      "$HOME/.local/bin/wallpaper-set" set "$path" >/dev/null 2>&1 || sc_fail "Could not apply wallpaper"
      ;;
    *) sc_fail "Unknown wallpaper action: $key" ;;
  esac
}


sc_monitor_get() {
  local name="$1" field="$2"
  hyprctl monitors all -j 2>/dev/null | python3 -c '
import sys, json, re
name, field = sys.argv[1], sys.argv[2]
try:
    monitors = json.load(sys.stdin)
except Exception:
    sys.exit(1)
m = next((x for x in monitors if x.get("name") == name), None)
if not m:
    sys.exit(1)
width = int(m.get("width", 0) or 0)
height = int(m.get("height", 0) or 0)
refresh = round(float(m.get("refreshRate", 0) or 0))
scale = float(m.get("scale", 1) or 1)
transform = int(m.get("transform", 0) or 0)
if field == "mode":
    print(f"{width}x{height}@{refresh}")
elif field == "scale":
    print(f"{scale:g}")
elif field == "transform":
    print(transform)
elif field == "disabled":
    print(1 if m.get("disabled") else 0)
elif field == "x":
    print(int(m.get("x", 0) or 0))
elif field == "y":
    print(int(m.get("y", 0) or 0))
elif field == "description":
    print(m.get("description", ""))
elif field == "modes":
    print(", ".join(m.get("availableModes") or []))
elif field == "next_mode":
    modes = m.get("availableModes") or []
    if not modes:
        sys.exit(1)
    current = f"{width}x{height}@{refresh}"
    idx = 0
    for i, mode in enumerate(modes):
        if mode.startswith(current):
            idx = i
            break
    nxt = modes[(idx + 1) % len(modes)]
    nxt = re.sub(r"(?:\.00)?Hz$", "", nxt)
    print(nxt)
elif field == "next_scale":
    scales = [1.0, 1.25, 1.5, 2.0]
    nxt = next((v for v in scales if v > scale + 0.01), scales[0])
    print(f"{nxt:g}")
elif field == "next_transform":
    print((transform + 1) % 4)
' "$name" "$field"
}

sc_monitor_eval() {
  local name="$1" spec="$2"
  hyprctl eval "hl.monitor({ output = \"$name\", $spec })" >/dev/null 2>&1 || sc_fail "Could not update display $name"
}

sc_displays_entries() {
  local name desc mode scale transform disabled x y count=0
  if ! sc_have hyprctl; then
    sc_emit "Hyprland IPC not available" "Install/start Hyprland" noop
    return
  fi
  while IFS=$'\t' read -r name desc mode scale transform disabled x y; do
    [ -n "$name" ] || continue
    count=$((count + 1))
    if [ "$disabled" = "1" ]; then
      sc_emit "$name — disabled" "$desc" noop
      sc_emit "Enable $name" "Re-enable at preferred mode" "disp-enable:$name"
    else
      sc_emit "$name — $mode" "$desc · scale ${scale}x · pos ${x},${y} · rot ${transform}" "disp-focus:$name"
      sc_emit "Cycle mode/refresh: $name" "Current: $mode" "disp-mode:$name"
      sc_emit "Cycle scale: $name" "Current: ${scale}x" "disp-scale:$name"
      sc_emit "Cycle position: $name" "auto / right / left / above / below" "disp-pos:$name"
      sc_emit "Rotate display: $name" "Current transform: $transform (0/90/180/270)" "disp-rotate:$name"
      sc_emit "Disable $name" "Turn off this output" "disp-disable:$name"
    fi
    sc_emit "Focus $name" "Focus this monitor" "disp-focus:$name"
  done < <(hyprctl monitors all -j 2>/dev/null | python3 -c '
import sys, json
try:
    monitors = json.load(sys.stdin)
except Exception:
    sys.exit(0)
for m in monitors:
    width = int(m.get("width", 0) or 0)
    height = int(m.get("height", 0) or 0)
    refresh = round(float(m.get("refreshRate", 0) or 0))
    scale = float(m.get("scale", 1) or 1)
    print("\t".join([
        str(m.get("name", "")),
        str(m.get("description", "")),
        f"{width}x{height}@{refresh}",
        f"{scale:g}",
        str(int(m.get("transform", 0) or 0)),
        "1" if m.get("disabled") else "0",
        str(int(m.get("x", 0) or 0)),
        str(int(m.get("y", 0) or 0)),
    ]))
')
  if [ "$count" -eq 0 ]; then
    sc_emit "No displays detected" "Check Hyprland outputs" noop
  else
    sc_emit "Extend all displays (auto)" "Reset outputs to preferred/auto layout" "disp-extend"
    sc_emit "Mirror secondary displays" "Mirror onto the first output" "disp-mirror"
  fi
}

sc_displays_action() {
  local key="${1:-}" name mode scale transform x y pos next posfile
  case "$key" in
    disp-focus:*)
      name="${key#disp-focus:}"
      hyprctl dispatch "hl.dsp.focus({monitor=\"$name\"})" >/dev/null 2>&1 || true
      ;;
    disp-mode:*)
      name="${key#disp-mode:}"
      mode=$(sc_monitor_get "$name" next_mode) || { sc_fail "Could not read modes for $name"; return 1; }
      scale=$(sc_monitor_get "$name" scale)
      transform=$(sc_monitor_get "$name" transform)
      x=$(sc_monitor_get "$name" x); y=$(sc_monitor_get "$name" y)
      sc_monitor_eval "$name" "mode = \"$mode\", position = \"${x}x${y}\", scale = $scale, transform = $transform"
      ;;
    disp-scale:*)
      name="${key#disp-scale:}"
      scale=$(sc_monitor_get "$name" next_scale) || { sc_fail "Could not read scale for $name"; return 1; }
      mode=$(sc_monitor_get "$name" mode)
      transform=$(sc_monitor_get "$name" transform)
      x=$(sc_monitor_get "$name" x); y=$(sc_monitor_get "$name" y)
      sc_monitor_eval "$name" "mode = \"$mode\", position = \"${x}x${y}\", scale = $scale, transform = $transform"
      ;;
    disp-rotate:*)
      name="${key#disp-rotate:}"
      transform=$(sc_monitor_get "$name" next_transform) || { sc_fail "Could not read transform for $name"; return 1; }
      mode=$(sc_monitor_get "$name" mode)
      scale=$(sc_monitor_get "$name" scale)
      x=$(sc_monitor_get "$name" x); y=$(sc_monitor_get "$name" y)
      sc_monitor_eval "$name" "mode = \"$mode\", position = \"${x}x${y}\", scale = $scale, transform = $transform"
      ;;
    disp-pos:*)
      name="${key#disp-pos:}"
      posfile="$SC_LIB_DIR/display-pos-${name//[^A-Za-z0-9_.-]/_}"
      mkdir -p "$SC_LIB_DIR"
      pos=$(cat "$posfile" 2>/dev/null || printf 'auto')
      case "$pos" in
        auto) next="auto-right" ;;
        auto-right) next="auto-left" ;;
        auto-left) next="auto-up" ;;
        auto-up) next="auto-down" ;;
        *) next="auto" ;;
      esac
      printf '%s\n' "$next" >"$posfile"
      mode=$(sc_monitor_get "$name" mode)
      scale=$(sc_monitor_get "$name" scale)
      transform=$(sc_monitor_get "$name" transform)
      sc_monitor_eval "$name" "mode = \"$mode\", position = \"$next\", scale = $scale, transform = $transform"
      ;;
    disp-disable:*)
      name="${key#disp-disable:}"
      sc_monitor_eval "$name" "disabled = true"
      ;;
    disp-enable:*)
      name="${key#disp-enable:}"
      sc_monitor_eval "$name" "disabled = false, mode = \"preferred\", position = \"auto\", scale = 1, transform = 0"
      ;;
    disp-extend)
      while read -r name _; do
        [ -n "$name" ] || continue
        sc_monitor_eval "$name" "disabled = false, mode = \"preferred\", position = \"auto\", scale = 1, transform = 0"
      done < <(hyprctl monitors all -j 2>/dev/null | python3 -c 'import sys,json
try: ms=json.load(sys.stdin)
except Exception: sys.exit(0)
for m in ms: print(m.get("name",""), "")')
      ;;
    disp-mirror)
      local names=() primary=""
      while read -r name; do
        [ -n "$name" ] && names+=("$name")
      done < <(hyprctl monitors all -j 2>/dev/null | python3 -c 'import sys,json
try: ms=json.load(sys.stdin)
except Exception: sys.exit(0)
for m in ms:
    if not m.get("disabled"): print(m.get("name",""))')
      [ "${#names[@]}" -ge 2 ] || { sc_fail "Need at least two active displays to mirror"; return 1; }
      primary="${names[0]}"
      for name in "${names[@]:1}"; do
        sc_monitor_eval "$name" "mirror = \"$primary\", mode = \"preferred\", position = \"auto\", scale = 1"
      done
      ;;
    *) sc_fail "Unknown display action: $key" ;;
  esac
}

sc_no_reopen() {
  SC_NO_REOPEN=1
}
