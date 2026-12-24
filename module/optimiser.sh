#!/system/bin/sh
# Backend for the App Optimiser WebUI. It only drives Android's own
# "cmd package compile" and "am force-stop"; it never touches app data or system files.
#
#   optimiser.sh list                 one "u|s <package> <filter>" line per app
#   optimiser.sh active               "run <package>" for each of the user's apps with a live
#                                     process, "keep <package>" for apps that are never stopped
#   optimiser.sh start MODE PKG...    MODE: speed-profile | speed | reset | kill
#   optimiser.sh status               progress of the current or last run
#   optimiser.sh stop                 stop after the app being worked on

STATE=${APP_OPTIMISER_STATE:-/data/adb/app_optimiser}
LOCK=$STATE/lock
SELF=$0

die() { echo "error: $*" >&2; exit 1; }

valid_pkg() {
  case $1 in
    '' | -* | *[!A-Za-z0-9._]*) return 1 ;;
  esac
}

# The PID alone is not enough: after a reboot it can belong to something else.
running() {
  [ -f "$LOCK/pid" ] || return 1
  read -r pid < "$LOCK/pid" || return 1
  [ -n "$pid" ] && tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | grep -q 'optimiser\.sh worker'
}

list() {
  third=$(pm list packages -3) || die "could not list apps"
  system=$(pm list packages -s) || die "could not list system apps"
  {
    echo "$third" | sed -n 's/^package:/P u /p'
    echo "$system" | sed -n 's/^package:/P s /p'
    dumpsys package dexopt 2>/dev/null
  } | awk '
    $1 == "P" && NF == 3 { type[$3] = $2; next }
    /^ *\[[A-Za-z0-9._]+\] *$/ { gsub(/[][ \r]/, ""); pkg = $0; next }
    pkg != "" && !(pkg in filter) && match($0, /\[status=[^]]*\]/) {
      filter[pkg] = substr($0, RSTART + 8, RLENGTH - 9)
    }
    END {
      for (p in type) {
        if (p == "android") continue
        f = (p in filter) ? filter[p] : "unknown"
        gsub(/ /, "_", f)
        print type[p], p, f
      }
    }'
}

user_apps() { pm list packages -3 | sed -n 's/^package://p' | tr -d '\r'; }

# Apps that must survive "kill": root managers, the app on screen (normally the
# manager showing this WebUI, even if renamed) and the current keyboard.
keep() {
  echo com.rifsxd.ksunext
  echo me.weishu.kernelsu
  dumpsys activity activities 2>/dev/null | grep -E 'topResumedActivity|mResumedActivity' |
    sed -n 's/.* \([A-Za-z0-9._]*\)\/.*/\1/p'
  settings get secure default_input_method 2>/dev/null | sed -n 's/\/.*//p'
}

active() {
  {
    user_apps | sed 's/^/U /'
    ps -A -o NAME | sed 's/:.*//; s/^ */R /'
    keep | sed 's/^/K /'
  } | awk '
    $1 == "U" { user[$2] = 1; next }
    $1 == "R" && ($2 in user) { run[$2] = 1 }
    $1 == "K" && ($2 in user) { kept[$2] = 1 }
    END { for (p in run) print "run", p; for (p in kept) print "keep", p }'
}

start() {
  mode=$1
  case $mode in
    speed-profile | speed | reset | kill) ;;
    *) die "unknown mode" ;;
  esac
  shift
  [ $# -gt 0 ] || die "no apps selected"
  for p in "$@"; do valid_pkg "$p" || die "bad package name"; done

  mkdir -p "$STATE" || die "cannot write to $STATE"
  if ! mkdir "$LOCK" 2>/dev/null; then
    # Another start may have made the lock but not written its PID yet.
    [ -f "$LOCK/pid" ] || sleep 1
    running && die "already running"
    rm -rf "$LOCK"
    mkdir "$LOCK" 2>/dev/null || die "already running"
  fi

  rm -f "$STATE/stop" "$STATE/current"
  : > "$STATE/results"
  echo $# > "$STATE/total"
  echo "$mode" > "$STATE/mode"
  # Detached, so closing the WebUI does not interrupt it.
  nohup sh "$SELF" worker "$mode" "$@" > /dev/null 2>&1 < /dev/null &
  echo $! > "$LOCK/pid"
}

worker() {
  mode=$1
  shift
  trap 'rm -rf "$LOCK" "$STATE/current" "$STATE/stop"' EXIT
  trap 'exit 1' HUP INT TERM
  if [ "$mode" = kill ]; then
    users=$(user_apps)
    kept=$(keep)
  fi
  for p in "$@"; do
    [ -f "$STATE/stop" ] && break
    echo "$p" > "$STATE/current"
    if [ "$mode" = kill ]; then
      if ! echo "$users" | grep -Fqx "$p" || echo "$kept" | grep -Fqx "$p"; then
        out="protected, so it was left running"
      elif out=$(am force-stop "$p" 2>&1) && [ -z "$out" ]; then
        out=Success
      fi
    elif [ "$mode" = reset ]; then
      out=$(cmd package compile --reset "$p" 2>&1)
    else
      out=$(cmd package compile -m "$mode" "$p" 2>&1)
    fi
    case $out in
      *Success*) echo "$p ok" >> "$STATE/results" ;;
      *) echo "$p fail $(echo "$out" | tr '\r\n\t' '   ' | cut -c1-160)" >> "$STATE/results" ;;
    esac
  done
}

status() {
  if running; then echo "running 1"; else echo "running 0"; fi
  [ -f "$STATE/stop" ] && echo "stopping 1"
  for k in total mode current; do
    [ -f "$STATE/$k" ] && echo "$k $(cat "$STATE/$k" 2>/dev/null)"
  done
  [ -f "$STATE/results" ] && sed 's/^/result /' "$STATE/results"
  return 0
}

case $1 in
  list) list ;;
  active) active ;;
  start) shift; start "$@" ;;
  worker) shift; worker "$@" ;;
  status) status ;;
  stop) if running; then : > "$STATE/stop"; fi ;;
  *) die "usage: optimiser.sh list|active|start|status|stop" ;;
esac
