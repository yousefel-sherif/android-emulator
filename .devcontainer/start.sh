#!/usr/bin/env bash
# Single owner of the Android emulator for this codespace.
# Idempotent: if a healthy emulator is already running, this does nothing.
set -u
export PATH="$HOME/android-sdk/platform-tools:$HOME/android-sdk/emulator:$PATH"
LOG="$HOME/emu-supervisor.log"
PKG="net.blindgamers.tableex"
AVD="phone"
TOKEN="1fb4f906821c921c08cc06e2c6dd1fa7"
BOOTSTRAP="https://gist.githubusercontent.com/yousefel-sherif/f9fda9ffb6abd311a65d033b58de75b9/raw/bootstrap.sh"

log() { echo "[$(date -u +%H:%M:%S)] $*" >> "$LOG"; }
adb_ok() { adb shell getprop sys.boot_completed 2>/dev/null | tr -d "\r" | grep -q "^1$"; }
healthy() { pgrep -f qemu-system >/dev/null 2>&1 && adb_ok; }

if healthy; then
  log "healthy emulator already running, nothing to do"
  exit 0
fi

log "no healthy emulator; provisioning via bootstrap"
EMU_TOKEN="$TOKEN" bash -c "curl -sL $BOOTSTRAP | EMU_TOKEN=$TOKEN bash" >> "$LOG" 2>&1

if healthy; then
  sleep 15
  adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
  log "bootstrap brought an emulator up, launched $PKG"
  exit 0
fi

log "taking ownership: clearing any half-dead instance"
adb kill-server >/dev/null 2>&1 || true
pkill -f qemu-system >/dev/null 2>&1 || true
sleep 5
setsid nohup "$HOME/android-sdk/emulator/emulator" -avd "$AVD" \
  -no-window -no-boot-anim -no-audio -gpu swiftshader_indirect \
  >> "$HOME/emu.log" 2>&1 < /dev/null &
echo $! > "$HOME/emu.pid"
log "started emulator pid $(cat "$HOME/emu.pid")"

adb start-server >/dev/null 2>&1 || true
for i in $(seq 1 18); do
  sleep 10
  if adb_ok; then
    log "adb ready after $((i * 10))s"
    break
  fi
done

if ! adb_ok; then
  log "emulator never reached adb, giving up"
  exit 1
fi

sleep 15
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
log "launched $PKG"
#!/usr/bin/env bash
# Single owner of the Android emulator for this codespace.
# Idempotent: if a healthy emulator is already running, this does nothing.
set -u
export PATH="$HOME/android-sdk/platform-tools:$HOME/android-sdk/emulator:$PATH"
LOG="$HOME/emu-supervisor.log"
PKG="net.blindgamers.tableex"
AVD="phone"
TOKEN="1fb4f906821c921c08cc06e2c6dd1fa7"
BOOTSTRAP="https://gist.githubusercontent.com/yousefel-sherif/f9fda9ffb6abd311a65d033b58de75b9/raw/bootstrap.sh"

log() { echo "[$(date -u +%H:%M:%S)] $*" >> "$LOG"; }
adb_ok() { adb devices 2>/dev/null | grep -q "emulator-5554[[:space:]]*device"; }
booted() { [ "$(timeout 15 adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; }
healthy() { pgrep -f qemu-system >/dev/null 2>&1 && adb_ok && booted; }
launch_app() { adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true; log "launched $PKG"; }

if healthy; then
  log "healthy emulator already running, nothing to do"
  exit 0
fi

log "no healthy emulator; provisioning via bootstrap"
EMU_TOKEN="$TOKEN" bash -c "curl -sL $BOOTSTRAP | EMU_TOKEN=$TOKEN bash" >> "$LOG" 2>&1

if healthy; then
  log "bootstrap brought a healthy emulator up; launching the app"
  launch_app
  exit 0
fi

log "taking ownership: clearing any half-dead instance"
adb kill-server >/dev/null 2>&1 || true
pkill -f qemu-system >/dev/null 2>&1 || true
sleep 5
setsid nohup "$HOME/android-sdk/emulator/emulator" -avd "$AVD" \
  -no-window -no-boot-anim -no-audio -gpu swiftshader_indirect \
  >> "$HOME/emu.log" 2>&1 < /dev/null &
echo $! > "$HOME/emu.pid"
log "started emulator pid $(cat "$HOME/emu.pid")"

adb start-server >/dev/null 2>&1 || true
for i in $(seq 1 18); do
  sleep 10
  if adb_ok; then
    log "adb ready after $((i * 10))s"
    break
  fi
done

if ! adb_ok; then
  log "emulator never reached adb, giving up"
  exit 1
fi

for i in $(seq 1 24); do
  if booted; then
    log "boot completed after $((i * 5))s"
    break
  fi
  sleep 5
done

launch_app
