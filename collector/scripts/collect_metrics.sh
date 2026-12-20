#!/usr/bin/env bash
# Collect one real sample. CPU and network rates are measured across a short interval.
set -euo pipefail

read_cpu_counters() {
  awk '$1 == "cpu" { busy=$2+$3+$4+$7+$8+$9; total=busy+$5+$6+$10; print busy, total; exit }' /proc/stat
}

read_network_totals() {
  awk -F: 'NR > 2 { name=$1; gsub(/^[ \t]+|[ \t]+$/, "", name); if (name != "lo") { gsub(/^[ \t]+/, "", $2); n=split($2, f, /[ \t]+/); rx+=f[1]; tx+=f[9] } } END { print rx+0, tx+0 }' /proc/net/dev
}

read -r cpu_busy_before cpu_total_before < <(read_cpu_counters)
read -r net_rx_before net_tx_before < <(read_network_totals)
sample_seconds=${CPU_SAMPLE_SECONDS:-1}
sleep "$sample_seconds"
read -r cpu_busy_after cpu_total_after < <(read_cpu_counters)
read -r net_rx_after net_tx_after < <(read_network_totals)

cpu_percent=$(awk -v b0="$cpu_busy_before" -v t0="$cpu_total_before" -v b1="$cpu_busy_after" -v t1="$cpu_total_after" 'BEGIN { dt=t1-t0; if (dt>0) printf "%.2f", 100*(b1-b0)/dt; else printf "" }')
net_rx_rate=$(awk -v a="$net_rx_before" -v b="$net_rx_after" -v s="$sample_seconds" 'BEGIN { if (s>0 && b>=a) printf "%.2f", (b-a)/s; else printf "" }')
net_tx_rate=$(awk -v a="$net_tx_before" -v b="$net_tx_after" -v s="$sample_seconds" 'BEGIN { if (s>0 && b>=a) printf "%.2f", (b-a)/s; else printf "" }')
memory_used=$(awk '
  $1=="MemTotal:" { total=$2 }
  $1=="MemAvailable:" { available=$2 }
  $1=="MemFree:" { free=$2 }
  $1=="Buffers:" { buffers=$2 }
  $1=="Cached:" { cached=$2 }
  END { if (total>0) { if (available=="") available=free+buffers+cached; printf "%.2f", 100*(total-available)/total } }
' /proc/meminfo)
disk_free=$(df -P / | awk 'NR==2 { if ($2>0) printf "%.2f", 100*$4/$2 }')
load_1m=$(awk '{print $1}' /proc/loadavg)
runnable=$(awk '$1=="procs_running" {print $2; exit}' /proc/stat)

temperature=""
read_temperature_file() {
  local sensor_file=$1 raw
  [[ -r "$sensor_file" ]] || return 1
  raw=$(<"$sensor_file")
  [[ "$raw" =~ ^[0-9]+$ ]] || return 1
  awk -v n="$raw" 'BEGIN { if(n>1000) n=n/1000; printf "%.2f", n }'
}

# Only call a reading CPU temperature when the kernel identifies a CPU sensor.
for hwmon_dir in /sys/class/hwmon/hwmon*; do
  [[ -r "$hwmon_dir/name" ]] || continue
  sensor_name=$(<"$hwmon_dir/name")
  case "${sensor_name,,}" in
    *coretemp*|*k10temp*|*cpu_thermal*|*zenpower*|*cpu*)
      if temperature=$(read_temperature_file "$hwmon_dir/temp1_input"); then break; fi
      ;;
  esac
done
if [[ -z "$temperature" ]]; then
  for zone_dir in /sys/class/thermal/thermal_zone*; do
    [[ -r "$zone_dir/type" ]] || continue
    zone_type=$(<"$zone_dir/type")
    case "${zone_type,,}" in
      *cpu-thermal*|*x86_pkg_temp*|*soc_thermal*|*cpu_temp*)
        if temperature=$(read_temperature_file "$zone_dir/temp"); then break; fi
        ;;
    esac
  done
fi

timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)
scope=${SYSPET_SCOPE:-linux-host}
extra_name=${FEVER_EXTRA_METRIC_NAME:-cpu_runnable_processes}
printf '%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n' \
  "$timestamp" "$scope" "$cpu_percent" "$memory_used" "$disk_free" \
  "$net_rx_rate" "$net_tx_rate" "$load_1m" "$temperature" "$extra_name" "$runnable"
