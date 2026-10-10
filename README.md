# Omarchy Battery & Charge Limit

A customized shell bar widget plugin for [Omarchy Linux](https://omarchy.org/) that adds quick hardware battery charge limit controls (`60%`, `80%`, and `100%`) directly inside the top bar's power panel.

---

## ⚡ About & Origin

In stock Omarchy, the power panel can detect and display when a battery charge limit is active (e.g. showing `Threshold: Holding`), but offers no graphical controls to change it. Laptop users previously had to resort to manual terminal commands (`echo 80 | sudo tee ...`) or third-party CLI tools.

This plugin is an enhancement built on top of Omarchy's official `omarchy.power` bar widget. It adds an intuitive, themed **CHARGE LIMIT** section right below the power profile selector.

---

## ✨ Features

- **Quick Threshold Selector (60% / 80% / 100%)**:
  - `󰁾 60%`: Maximum battery longevity for laptops permanently connected to AC power on a desk.
  - `󰂀 80%`: Recommended sweet spot for daily mobile use to prevent battery degradation over years.
  - `󰁹 100%`: Full charge when traveling or when maximum on-battery runtime is required.
- **Hardware Integration**: Directly interfaces with Linux kernel sysfs (`/sys/class/power_supply/BAT*/charge_control_end_threshold`), supporting modern laptops from ASUS, Lenovo (ThinkPad), Dell, Framework, and others.
- **Boot Persistence**: Ensures your chosen threshold persists across reboots automatically via `/etc/tmpfiles.d/`.
- **Passwordless Execution**: Includes a lightweight helper and sudoers rule so clicking a preset in the UI never prompts for a password or blocks the interface.
- **Graceful Fallback**: Automatically detects whether your hardware supports charge thresholds. On desktops or unsupported hardware, the charge limit section cleanly hides while the rest of the power panel works normally.
- **Seamlessly Themed**: Uses Omarchy's native `Style` design tokens, Nerd Font battery glyphs, and active button highlights.

---

## 🚀 Installation

### 1. Install and enable the plugin
Run Omarchy's built-in plugin installer:

```bash
omarchy plugin add https://github.com/Dessection/omarchy-battery-threshold.git --enable
```

### 2. Run the helper setup
Run the included setup script once to install the threshold helper and sudoers permission:

```bash
~/.config/omarchy/plugins/dessection.power/setup.sh
```

### 3. Restart the shell
Restart the Omarchy shell to load the new widget:

```bash
omarchy restart shell
```

---

## 🔄 Updating

To update to the latest version at any time:

```bash
omarchy plugin update dessection.power
omarchy restart shell
```

---

## 🗑️ Uninstallation

To remove the plugin and revert to stock Omarchy power panel:

```bash
omarchy plugin remove dessection.power
omarchy plugin enable omarchy.power
omarchy restart shell
```

*(Optional) Clean up the helper:*
```bash
sudo rm -f /usr/local/bin/omarchy-battery-limit /etc/sudoers.d/99-omarchy-battery-limit /etc/tmpfiles.d/battery-charge-threshold.conf
```
