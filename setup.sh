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
  60|80|100) ;;
  *) echo "Usage: omarchy-battery-limit <60|80|100>" >&2; exit 1 ;;
esac

for bat in /sys/class/power_supply/BAT*; do
  if [[ -f "$bat/charge_control_end_threshold" ]]; then
    echo "$LIMIT" > "$bat/charge_control_end_threshold" || true
  fi
done

mkdir -p /etc/tmpfiles.d
echo "w /sys/class/power_supply/BAT*/charge_control_end_threshold - - - - $LIMIT" > /etc/tmpfiles.d/battery-charge-threshold.conf
echo "Battery charge limit set to ${LIMIT}%"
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
