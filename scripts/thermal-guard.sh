#!/usr/bin/env bash
# Pause a docker container while the CPU is too hot, resume it once it cools down.
#
# Usage: scripts/thermal-guard.sh <container-name> [high_c] [low_c] [interval_s]
# Exits on its own when the container no longer exists.

set -u

container="${1:?container name required}"
high="${2:-85}"
low="${3:-70}"
interval="${4:-5}"
log="${THERMAL_GUARD_LOG:-build/thermal-guard.log}"

mkdir -p "$(dirname "$log")"

# Highest temperature (°C) reported by coretemp, falling back to any thermal zone.
read_temp() {
    local max=0 t f
    for f in /sys/class/hwmon/hwmon*/temp*_input; do
        [ -r "$f" ] || continue
        case "$(cat "$(dirname "$f")/name" 2>/dev/null)" in
            coretemp|k10temp|zenpower|cpu_thermal) ;;
            *) continue ;;
        esac
        t=$(( $(cat "$f") / 1000 ))
        [ "$t" -gt "$max" ] && max=$t
    done
    if [ "$max" -eq 0 ]; then
        for f in /sys/class/thermal/thermal_zone*/temp; do
            [ -r "$f" ] || continue
            t=$(( $(cat "$f") / 1000 ))
            [ "$t" -gt "$max" ] && max=$t
        done
    fi
    echo "$max"
}

paused=0
peak=0
started=0

echo "$(date '+%F %T') guard start: container=$container pause>=${high}C resume<=${low}C" >> "$log"

while :; do
    state=$(docker inspect -f '{{.State.Status}}' "$container" 2>/dev/null) || state=""
    if [ -z "$state" ]; then
        # Container not created yet (wait up to ~60s) or already finished.
        if [ "$started" -eq 1 ] || [ "$SECONDS" -gt 60 ]; then break; fi
        sleep 1
        continue
    fi
    started=1

    temp=$(read_temp)
    [ "$temp" -gt "$peak" ] && peak=$temp

    if [ "$paused" -eq 0 ] && [ "$temp" -ge "$high" ] && [ "$state" = "running" ]; then
        docker pause "$container" >/dev/null 2>&1 && paused=1
        echo "$(date '+%F %T') ${temp}C >= ${high}C: paused build" | tee -a "$log" >&2
    elif [ "$paused" -eq 1 ] && [ "$temp" -le "$low" ]; then
        docker unpause "$container" >/dev/null 2>&1
        paused=0
        echo "$(date '+%F %T') ${temp}C <= ${low}C: resumed build" | tee -a "$log" >&2
    fi
    sleep "$interval"
done

echo "$(date '+%F %T') guard stop: peak=${peak}C" | tee -a "$log" >&2
