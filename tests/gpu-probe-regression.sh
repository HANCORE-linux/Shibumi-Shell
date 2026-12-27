#!/usr/bin/env bash

set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
helper="$repo_root/hancore.shibumi.cpu/scripts/shibumi-gpu-probe"
fixture_bin="$repo_root/tests/fixtures/gpu-bin"
fixture_root=$(mktemp -d /tmp/shibumi-gpu-probe.XXXXXX)
trap 'rm -rf -- "$fixture_root"' EXIT
export XDG_RUNTIME_DIR="$fixture_root"

fail() {
  printf 'GPU probe regression failed: %s\n' "$*" >&2
  exit 1
}

[[ -x $helper ]] || fail "helper is missing or not executable"

nvidia_sys="$fixture_root/nvidia-sys"
nvidia_pci="$nvidia_sys/bus/pci/devices/0000:01:00.0"
mkdir -p "$nvidia_sys/class/drm/card0" "$nvidia_pci" \
  "$nvidia_sys/bus/pci/drivers/nvidia"
ln -s "$nvidia_pci" "$nvidia_sys/class/drm/card0/device"
ln -s "$nvidia_sys/bus/pci/drivers/nvidia" "$nvidia_pci/driver"
# The second NVIDIA GPU has a PCI driver binding but no DRM node.
second="$nvidia_sys/bus/pci/devices/0000:02:00.0"
mkdir -p "$second"
ln -s "$nvidia_sys/bus/pci/drivers/nvidia" "$second/driver"
ln -s "$second" "$second/driver/0000:02:00.0"
nvidia_output=$(env \
  PATH="$fixture_bin:/usr/bin" \
  SHIBUMI_GPU_SYS_ROOT="$nvidia_sys" \
  "$helper")
[[ $(sed -n '1p' <<<"$nvidia_output") \
    == 'nvidia|28|39|1908|8192' \
  && $(sed -n '2p' <<<"$nvidia_output") \
    == 'meta|NVIDIA GeForce RTX 2080 SUPER|nvidia|610.43.03' ]] \
  || fail "pre-upgrade NVIDIA parser compatibility changed"
grep -Fxq 'device|pci:0000:01:00.0|nvidia|28|39|1908|8192|NVIDIA GeForce RTX 2080 SUPER|nvidia|610.43.03||||-1|0|60|-1' \
  <<<"$nvidia_output" || fail "first NVIDIA device changed"
grep -Fxq 'device|pci:0000:02:00.0|nvidia|72|61|12288|24576|NVIDIA GeForce RTX 4090|nvidia|610.43.03||||-1|32|179|-1' \
  <<<"$nvidia_output" || fail "second NVIDIA device changed"
[[ $(grep -c '^device|' <<<"$nvidia_output") -eq 2 ]] \
  || fail "NVIDIA devices were duplicated through DRM"
grep -Fxq 'status|ok' <<<"$nvidia_output" \
  || fail "NVIDIA completion marker changed"
if grep -Eq '^(proc|counter)\|' <<<"$nvidia_output"; then
  fail "NVIDIA probe still emits process details"
fi

retry=$(env PATH="$fixture_bin:/usr/bin" SHIBUMI_GPU_SYS_ROOT="$nvidia_sys" SHIBUMI_TEST_REJECT_SHORT=1 \
  SHIBUMI_TEST_QUERY_LOG="$fixture_root/retry" "$helper")
[[ $retry == "$nvidia_output" && $(grep -c ' -i ' "$fixture_root/retry") == 2 ]] \
  || fail 'rejected NVIDIA slot query lost or mixed up devices'
rm "$second/driver/0000:02:00.0"
decimal_output=$(env PATH="$fixture_bin:/usr/bin" SHIBUMI_GPU_SYS_ROOT="$nvidia_sys" \
  SHIBUMI_TEST_NVIDIA_DECIMAL=1 "$helper")
grep -Fxq 'device|pci:0000:01:00.0|nvidia|7|51|3406|12282|NVIDIA GeForce RTX 4070 SUPER|nvidia|620.73.04||||-1|0|11|-1' \
  <<<"$decimal_output" || fail "fractional NVIDIA temperature dropped or misrounded the device"
[[ $(grep -c '^device|' <<<"$decimal_output") -eq 1 ]] || fail "fractional NVIDIA device duplicated through DRM"

nvidia_fallback_output=$(env \
  PATH="$fixture_bin:/usr/bin" \
  SHIBUMI_GPU_SYS_ROOT="$nvidia_sys" \
  SHIBUMI_TEST_NVIDIA_MALFORMED_BUS=1 \
  SHIBUMI_TEST_GPU_MODEL='Fallback NVIDIA GPU' \
  "$helper")
grep -Fxq 'device|pci:0000:01:00.0|sysfs|-1|-1|-1|-1|Fallback NVIDIA GPU|nvidia||card0|||-1|-1|-1|-1' \
  <<<"$nvidia_fallback_output" \
  || fail "malformed NVIDIA PCI ID did not fall back to stable DRM identity"
[[ $(grep -c '^device|' <<<"$nvidia_fallback_output") -eq 1 ]] \
  || fail "malformed NVIDIA PCI ID duplicated the DRM device"
if grep -Fq 'nvidia:' <<<"$nvidia_fallback_output"; then
  fail "unstable NVIDIA runtime index was published"
fi

nvidia_na_output=$(env \
  PATH="$fixture_bin:/usr/bin" \
  SHIBUMI_GPU_SYS_ROOT="$nvidia_sys" \
  SHIBUMI_TEST_NVIDIA_NA=1 \
  SHIBUMI_TEST_GPU_MODEL='Fallback NVIDIA GPU' \
  "$helper")
grep -Fxq 'device|pci:0000:01:00.0|nvidia|-1|39|1908|8192|NVIDIA GeForce RTX 2080 SUPER|nvidia|610.43.03||||-1|-1|43|-1' \
  <<<"$nvidia_na_output" || fail "N/A lost the NVIDIA name or unrelated metrics"
partial=$(env PATH="$fixture_bin:/usr/bin" SHIBUMI_GPU_SYS_ROOT="$nvidia_sys" SHIBUMI_TEST_PARTIAL=1 "$helper")
grep -Fxq 'device|pci:0000:01:00.0|nvidia|0|-1|-1|8192|NVIDIA RTX, Special|nvidia|610.43.03||||-1|-1|-1|-1' \
  <<<"$partial" || fail "comma, idle or partially unsupported NVIDIA fields misparsed"

mkdir -p "$nvidia_pci/power"
echo 0x10de >"$nvidia_pci/vendor"; echo 0x1462 >"$nvidia_pci/subsystem_vendor"
printf '96\n' >"$nvidia_pci/gpu_busy_percent"
for status in suspending suspended; do
  printf '%s\n' "$status" >"$nvidia_pci/power/runtime_status"
  sleeping=$(env PATH="$fixture_bin:/usr/bin" SHIBUMI_GPU_SYS_ROOT="$nvidia_sys" \
    SHIBUMI_TEST_GPU_MODEL='NVIDIA Corporation AD102 [GeForce RTX 4090] (rev a1)' \
    SHIBUMI_TEST_QUERY_LOG="$fixture_root/queries" "$helper")
  [[ ! -e $fixture_root/queries ]] || fail "queried $status NVIDIA GPU"
  grep -Fxq 'device|pci:0000:01:00.0|sysfs|-1|-1|-1|-1|GeForce RTX 4090|nvidia||card0|MSI|NVIDIA|-1|-1|-1|-1' \
    <<<"$sleeping" || fail "$status GPU missing or sampled"
done

amd_sys="$fixture_root/amd-sys"
mkdir -p "$amd_sys/class/drm/card0" "$amd_sys/class/drm/card1" \
  "$amd_sys/bus/pci/drivers/amdgpu" "$amd_sys/module/amdgpu"
printf '%s\n' 6.14.2 >"$amd_sys/module/amdgpu/version"

amd_igpu="$amd_sys/bus/pci/devices/0000:03:00.0"
mkdir -p "$amd_igpu/hwmon/hwmon0"
ln -s "$amd_igpu" "$amd_sys/class/drm/card0/device"
ln -s "$amd_sys/bus/pci/drivers/amdgpu" "$amd_igpu/driver"
printf '%s\n' 17 >"$amd_igpu/gpu_busy_percent"
printf '%s\n' 49000 >"$amd_igpu/hwmon/hwmon0/temp1_input"

amd_dgpu="$amd_sys/bus/pci/devices/0000:04:00.0"
mkdir -p "$amd_dgpu/hwmon/hwmon0"
ln -s "$amd_dgpu" "$amd_sys/class/drm/card1/device"
ln -s "$amd_sys/bus/pci/drivers/amdgpu" "$amd_dgpu/driver"
printf '%s\n' 73 >"$amd_dgpu/gpu_busy_percent"
printf '%s\n' 61000 >"$amd_dgpu/hwmon/hwmon0/temp1_input"
printf '%s\n' 17179869184 >"$amd_dgpu/mem_info_vram_total"
printf '%s\n' 4294967296 >"$amd_dgpu/mem_info_vram_used"

amd_output=$(env \
  PATH="$fixture_bin:/usr/bin" \
  SHIBUMI_GPU_DISABLE_NVIDIA=1 \
  SHIBUMI_GPU_SYS_ROOT="$amd_sys" \
  SHIBUMI_TEST_GPU_MODEL_03='AMD Ryzen 9 7950X Integrated Graphics' \
  SHIBUMI_TEST_GPU_MODEL_04='AMD Radeon RX 7900 XTX' \
  "$helper")
[[ $(sed -n '1p' <<<"$amd_output") == 'sysfs|17|49|0|0' \
  && $(sed -n '2p' <<<"$amd_output") \
    == 'meta|AMD Ryzen 9 7950X Integrated Graphics|amdgpu|6.14.2' ]] \
  || fail "pre-upgrade AMD parser compatibility changed"
grep -Fxq 'device|pci:0000:03:00.0|sysfs|17|49|-1|-1|AMD Ryzen 9 7950X Integrated Graphics|amdgpu|6.14.2|card0|||-1|-1|-1|-1' \
  <<<"$amd_output" || fail "AMD integrated GPU changed"
grep -Fxq 'device|pci:0000:04:00.0|sysfs|73|61|4096|16384|AMD Radeon RX 7900 XTX|amdgpu|6.14.2|card1|||-1|-1|-1|-1' \
  <<<"$amd_output" || fail "AMD dedicated GPU changed"
[[ $(grep -c '^device|' <<<"$amd_output") -eq 2 ]] \
  || fail "multi-AMD enumeration changed"
grep -Fxq 'status|ok' <<<"$amd_output" \
  || fail "AMD completion marker changed"
if grep -Eq '^(proc|counter)\|' <<<"$amd_output"; then
  fail "AMD probe still emits process details"
fi

intel_sys="$fixture_root/intel-sys"
intel_pci="$intel_sys/bus/pci/devices/0000:05:00.0"
mkdir -p "$intel_sys/class/drm/card0" "$intel_pci/hwmon/hwmon0" \
  "$intel_sys/bus/pci/drivers/xe" "$intel_sys/module/xe"
ln -s "$intel_pci" "$intel_sys/class/drm/card0/device"
ln -s "$intel_sys/bus/pci/drivers/xe" "$intel_pci/driver"
printf '%s\n' 31 >"$intel_pci/gpu_busy_percent"
printf '%s\n' 49000 >"$intel_pci/hwmon/hwmon0/temp1_input"

intel_output=$(env \
  PATH="$fixture_bin:/usr/bin" \
  SHIBUMI_GPU_DISABLE_NVIDIA=1 \
  SHIBUMI_GPU_SYS_ROOT="$intel_sys" \
  SHIBUMI_TEST_GPU_MODEL='Intel Arc A770' \
  "$helper")
grep -Fxq 'device|pci:0000:05:00.0|sysfs|31|49|-1|-1|Intel Arc A770|xe||card0|||-1|-1|-1|-1' \
  <<<"$intel_output" || fail "Intel device changed"
grep -Fxq 'status|ok' <<<"$intel_output" \
  || fail "Intel completion marker changed"
if grep -Eq '^(proc|counter)\|' <<<"$intel_output"; then
  fail "Intel probe still emits process details"
fi

mkdir "$fixture_root/bin"
cat >"$fixture_root/bin/lspci" <<'SH'
#!/usr/bin/env bash
echo "$*" >>"$XDG_RUNTIME_DIR/lookups"
[[ -n ${SHIBUMI_TEST_GPU_MODEL:-} ]] || exit 1
printf '%s VGA compatible controller: %s\n' "$3" "$SHIBUMI_TEST_GPU_MODEL"
SH
chmod +x "$fixture_root/bin/lspci"
intel_sample() {
  env PATH="$fixture_root/bin:/usr/bin" SHIBUMI_GPU_SYS_ROOT="$intel_sys" timeout 2 "$helper"
}
echo 0x8086 >"$intel_pci/vendor"; echo 0x1234 >"$intel_pci/device"
echo 0x1028 >"$intel_pci/subsystem_vendor"; echo 0x5678 >"$intel_pci/subsystem_device"
echo 0x01 >"$intel_pci/revision"
facts=$fixture_root/shibumi-gpu/0000:05:00.0
export SHIBUMI_TEST_GPU_MODEL='Arc One'
[[ $(intel_sample) == *'|Arc One|xe||card0|Dell|Intel|'* ]] || fail 'initial card facts'
export SHIBUMI_TEST_GPU_MODEL='Arc Two'
echo 27 >"$intel_pci/gpu_busy_percent"
[[ $(intel_sample) == *'|27|49|-1|-1|Arc One|'* && $(wc -l <"$fixture_root/lookups") == 1 ]] || fail 'cached facts or fresh counters'
echo 0x5679 >"$intel_pci/subsystem_device"
[[ $(intel_sample) == *'|Arc Two|'* ]] || fail 'replaced board retained stale facts'
mv "$facts" "$fixture_root/saved"
ln -s "$fixture_root/saved" "$facts"
export SHIBUMI_TEST_GPU_MODEL='Arc Three'
[[ $(intel_sample) == *'|Arc Three|'* && -L $facts ]] || fail 'followed facts symlink'
rm "$facts"
echo damaged >"$facts"
unset SHIBUMI_TEST_GPU_MODEL
[[ $(intel_sample) == *'|Intel GPU|'* && $(wc -l <"$fixture_root/lookups") == 4 ]] || fail 'damaged facts not retried'
export SHIBUMI_TEST_GPU_MODEL='Recovered'
[[ $(intel_sample) == *'|Intel GPU|'* ]] || fail 'retried failed lookup too soon'
touch -d '2 minutes ago' "$facts"
[[ $(intel_sample) == *'|Recovered|'* ]] || fail 'never retried failed lookup'
xe=$intel_pci/tile0/gt0
mkdir -p "$xe"/{gtidle,freq0} "$intel_pci/power"
echo 123456789 >"$xe/gtidle/idle_residency_ms"
echo 0 >"$xe/freq0/act_freq"; echo 900 >"$xe/freq0/cur_freq"; echo 2500 >"$xe/freq0/max_freq"
[[ $(intel_sample) =~ \|123456789\|[0-9]{13}\|900\|2500 ]] || fail 'xe residency or zero actual clock fallback'
rm "$xe/freq0/act_freq"
[[ $(intel_sample) =~ \|123456789\|[0-9]{13}\|900\|2500 ]] || fail 'xe clock fallback'
i915=$intel_sys/class/drm/card0/gt/gt0
mkdir -p "$i915" "$intel_sys/bus/pci/drivers/i915"
ln -sfn "$intel_sys/bus/pci/drivers/i915" "$intel_pci/driver"
echo 4321 >"$i915/rc6_residency_ms"
echo 700 >"$i915/rps_act_freq_mhz"; echo 1800 >"$i915/rps_max_freq_mhz"
[[ $(intel_sample) =~ \|4321\|[0-9]{13}\|700\|1800 ]] || fail 'i915 GT values'
echo 0 >"$i915/rps_act_freq_mhz"; echo 850 >"$i915/rps_cur_freq_mhz"
[[ $(intel_sample) =~ \|4321\|[0-9]{13}\|850\|1800 ]] || fail 'i915 zero actual clock fallback'
echo suspended >"$intel_pci/power/runtime_status"
# A read would block and lose the card to the per-card deadline.
rm "$xe"/gtidle/* "$xe"/freq0/* "$i915"/*
mkfifo "$xe/gtidle/idle_residency_ms" "$xe"/freq0/{act_freq,cur_freq,max_freq} \
  "$i915"/{rc6_residency_ms,rps_act_freq_mhz,rps_max_freq_mhz}
for driver in i915 xe; do
  ln -sfn "$intel_sys/bus/pci/drivers/$driver" "$intel_pci/driver"
  [[ $(intel_sample) == *'|-1|-1|idle|-1'* && $(tail -1 "$fixture_root/lookups") == *'-F /dev/stdin' ]] || fail "suspended $driver"
done

mv "$amd_sys/class/drm/card0" "$amd_sys/class/drm/card2"
mv "$amd_sys/class/drm/card1" "$amd_sys/class/drm/card10"
mv "$amd_dgpu/hwmon/hwmon0/"{temp1_input,temp2_input}
printf '0\n' >"$amd_dgpu/hwmon/hwmon0/temp1_input"
rm "$amd_igpu/gpu_busy_percent" "$amd_dgpu/mem_info_vram_used"
ln -s "$intel_sys/class/drm/card0" "$amd_sys/class/drm/card0"
for driver in ast simpledrm mgag200; do
  mkdir -p "$amd_sys/bus/pci/drivers/$driver"
  ln -sfn "$amd_sys/bus/pci/drivers/$driver" "$intel_pci/driver"
  mixed=$(env PATH="$fixture_bin:/usr/bin" SHIBUMI_GPU_SYS_ROOT="$amd_sys" \
    SHIBUMI_TEST_GPU_MODEL_03='Advanced Micro Devices, Inc. [AMD/ATI] Phoenix (rev 02)' \
    SHIBUMI_TEST_GPU_MODEL_04='Advanced Micro Devices, Inc. [AMD/ATI] Navi 31 [Radeon RX 7900 XT/7900 XTX] (rev c8)' "$helper")
  [[ $(grep '^device|' <<<"$mixed") == 'device|pci:0000:03:00.0|sysfs|-1|49|-1|-1|AMD Phoenix|amdgpu|6.14.2|card2|||-1|-1|-1|-1
device|pci:0000:04:00.0|sysfs|73|61|-1|16384|Radeon RX 7900 XT/7900 XTX|amdgpu|6.14.2|card10|||-1|-1|-1|-1' ]] \
    || fail "DRM inventory, names or missing metrics with $driver"
done
printf '7550,\tC2,\tAMD Radeon RX 9070 GRE\n7550,\tC0,\tAMD Radeon RX 9070 XT\n' >"$fixture_root/amdgpu.ids"
echo 0x1002 >"$amd_dgpu/vendor"; echo 0x1da2 >"$amd_dgpu/subsystem_vendor"
echo 0x7550 >"$amd_dgpu/device"; echo 0xc0 >"$amd_dgpu/revision"
hw=$amd_dgpu/hwmon/hwmon0
echo 49000 >"$hw/temp1_input"; echo junction >"$hw/temp2_label"
echo 1240 >"$hw/fan1_input"; echo 82 >"$hw/pwm1"; echo 47500000 >"$hw/power1_average"
rx=$(env PATH="$fixture_bin:/usr/bin" SHIBUMI_GPU_SYS_ROOT="$amd_sys" SHIBUMI_GPU_AMDGPU_IDS="$fixture_root/amdgpu.ids" "$helper")
[[ $rx == *'|73|49|-1|16384|Radeon RX 9070 XT|amdgpu|6.14.2|card10|Sapphire|AMD|1240|32|48|61'* ]] || fail 'AMD identity or sensors'
echo 0x1022 >"$amd_dgpu/subsystem_vendor"
echo 0 >"$hw/temp1_input"
mkfifo "$amd_igpu/gpu_busy_percent"
bounded=$(env PATH="$fixture_bin:/usr/bin" SHIBUMI_GPU_SYS_ROOT="$amd_sys" timeout 2 "$helper")
[[ $bounded == *'|sysfs|73|61|-1|16384|'*$'partial\nstatus|ok' ]] || fail 'one blocked GPU lost its peer'

[[ $bounded == *'|card10||AMD|'* ]] || fail 'AMD subsystem reported as a board maker'

printf 'GPU probe regression passed\n'
