#!/bin/bash
# Checks what the helper reads from Omarchy and Hyprland, with stand-ins for
# both; the real config is never touched. Usage: tests/helper.sh
helper=$(cd "$(dirname "$0")/.." && pwd)/hotkey-wheel
dir=$(mktemp -d) || exit 1
trap 'rm -rf -- "$dir"' EXIT
mkdir -p "$dir/bin" "$dir/config/hypr"
export PATH="$dir/bin:$PATH" XDG_CONFIG_HOME="$dir/config"
check() { [[ $2 == "$3" ]] || { printf 'FAIL %s\n  got:  %q\n  want: %q\n' "$1" "$2" "$3"; exit 1; }; }

# --- records: the option of Omarchy 4.6, the entry line of older versions, neither
menu() { printf '%s\n' '#!/bin/bash' 'output_binding_records() { printf "SUPER + A → App\texec\tapp\n"; }' "$@" 'else echo MENU-OPENED; fi' >"$dir/bin/omarchy-menu-keybindings"; chmod +x "$dir/bin/omarchy-menu-keybindings"; }
want=$'SUPER + A → App\texec\tapp'
menu 'if [[ ${1:-} == "--print" ]]; then :' 'elif [[ ${1:-} == "--records" ]]; then output_binding_records'
check "records with --records" "$("$helper" records)" "$want"
menu 'if [[ $1 == "--print" || $1 == "-p" ]]; then :'
check "records from an older script" "$("$helper" records)" "$want"
menu 'if [[ $1 == "--list" ]]; then :'
check "an unknown script is not run" "$("$helper" records 2>&1)" "omarchy-menu-keybindings changed; cannot read its binds"

# --- state: the wheel's own binds are no conflict, another program's are
printf '#!/bin/bash\n[[ $1 == binds ]] && cat "%s/binds"\n' "$dir" >"$dir/bin/hyprctl"; chmod +x "$dir/bin/hyprctl"
bind() { printf 'bind\n\tflags: \n\tmodmask: 0\n\tsubmap: \n\tkey: %s\n\tkeycode: 0\n\tcatchall: false\n\tdescription: %s\n\tdispatcher: %s\n\targ: 1\n\n' "$@"; }
for own in __lua "function: 0x55d0c0de"; do
  { bind mouse:274 "Hotkey Wheel (hold)" "$own"; bind mouse:274 "Hotkey Wheel (release)" "$own"
    for button in 272 275 276; do bind "mouse:$button" "" "$own"; done; } >"$dir/binds"
  check "own binds as $own" "$("$helper" state)" setup
  bind mouse:275 "Go back" "HL.Dispatcher(exec)" >>"$dir/binds"
  check "another bind next to $own" "$("$helper" state)" $'setup\nconflict\tback\tGo back'
done
echo "hotkey-wheel: PASS"
