#!/bin/bash
set -euo pipefail

echo "=================================================="
echo "  Omarchy Battery & Charge Limit Plugin Setup"
echo "=================================================="
echo ""

# 1. Check hardware support
supported_bats=()
for bat in /sys/class/power_supply/BAT*; do
  if [[ -f "$bat/charge_control_end_threshold" ]]; then
    supported_bats+=("$(basename "$bat")")
  fi
done

if (( ${#supported_bats[@]} == 0 )); then
  echo "⚠️  WARNING: No battery sysfs node with 'charge_control_end_threshold' was found."
  echo "   This plugin requires a laptop that supports Linux kernel charge thresholds"
  echo "   (such as ASUS, Lenovo ThinkPad, Dell, Framework, etc.)."
  echo "   The power panel will still work normally, but charge limit buttons won't appear."
  echo ""
else
  echo "✅ Detected supported battery hardware: ${supported_bats[*]}"
fi

echo "==> Installing /usr/local/bin/omarchy-battery-limit..."

sudo tee /usr/local/bin/omarchy-battery-limit > /dev/null << 'EOF'
#!/bin/bash
set -euo pipefail

LIMIT="${1:-80}"
case "$LIMIT" in
  60) START=50 ;;
  80) START=70 ;;
  100) START=70 ;;
  *) echo "Usage: omarchy-battery-limit <60|80|100>" >&2; exit 1 ;;
esac
LOW_START=50

found=0
for bat in /sys/class/power_supply/BAT*; do
  end_file="$bat/charge_control_end_threshold"
  start_file="$bat/charge_control_start_threshold"
  [[ -w "$end_file" ]] || continue
  found=1

  # The kernel/ACPI clamps one threshold against the other (end cannot be
  # lower than start + 5, start cannot be higher than end - 5). Lower start
  # first, then raise end, then raise start to its target, so every
  # transition (60->80, 80->60, ...) lands on the requested values.
  if [[ -w "$start_file" ]]; then
    printf '%s\n' "$LOW_START" > "$start_file" || true
  fi
  printf '%s\n' "$LIMIT" > "$end_file" || true
  if [[ -w "$start_file" ]]; then
    printf '%s\n' "$START" > "$start_file" || true
  fi

  actual_end="$(cat "$end_file" 2>/dev/null || true)"
  actual_start="$(cat "$start_file" 2>/dev/null || true)"
  if [[ "$actual_end" != "$LIMIT" ]]; then
    echo "Failed to set charge limit to ${LIMIT}% on $(basename "$bat") (kernel reports ${actual_end:-?}%)" >&2
    exit 1
  fi
  if [[ -w "$start_file" && "$actual_start" != "$START" ]]; then
    echo "Failed to set charge start to ${START}% on $(basename "$bat") (kernel reports ${actual_start:-?}%)" >&2
    exit 1
  fi
done

if (( ! found )); then
  echo "No battery with charge threshold support found." >&2
  exit 1
fi

mkdir -p /etc/tmpfiles.d
{
  printf 'w /sys/class/power_supply/BAT*/charge_control_start_threshold - - - - %s\n' "$START"
  printf 'w /sys/class/power_supply/BAT*/charge_control_end_threshold - - - - %s\n' "$LIMIT"
} > /etc/tmpfiles.d/battery-charge-threshold.conf

# Let udev/UPower notice the new values
for bat in /sys/class/power_supply/BAT*; do
  [[ -e "$bat/charge_control_end_threshold" ]] || continue
  udevadm trigger --action=change "$bat" 2>/dev/null || true
done

echo "Battery charge limit set to ${LIMIT}% (start ${START}%)"
EOF

sudo chmod 755 /usr/local/bin/omarchy-battery-limit

# Also symlink for backward compatibility
if [[ ! -e /usr/local/bin/set-battery-limit ]]; then
  sudo ln -sf /usr/local/bin/omarchy-battery-limit /usr/local/bin/set-battery-limit
fi

echo "==> Configuring passwordless sudo rule for the helper..."
sudo tee /etc/sudoers.d/99-omarchy-battery-limit > /dev/null << 'EOF'
ALL ALL=(ALL) NOPASSWD: /usr/local/bin/omarchy-battery-limit, /usr/local/bin/set-battery-limit
EOF
sudo chmod 440 /etc/sudoers.d/99-omarchy-battery-limit

if sudo visudo -c > /dev/null 2>&1; then
  echo "✅ Sudoers syntax verified."
else
  echo "❌ Error in sudoers file! Removing to prevent lockout..."
  sudo rm -f /etc/sudoers.d/99-omarchy-battery-limit
  exit 1
fi

echo "==> Setting initial 80% charge threshold..."
sudo /usr/local/bin/omarchy-battery-limit 80 || true

echo ""
echo "🎉 Setup complete! The battery plugin is ready to use."
echo "If the plugin was already enabled, run: omarchy restart shell"
