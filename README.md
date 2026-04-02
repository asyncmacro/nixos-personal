# Retro-Modern NixOS

> A 2026 software stack running on a 2009 Dell Inspiron 1545.
> Modular, reproducible, and ready to scale to a second machine with minimal effort.

---

## Table of Contents

1. [Philosophy: Separation of Concerns](#1-philosophy-separation-of-concerns)
2. [Repository Structure](#2-repository-structure)
3. [First-Time Installation](#3-first-time-installation)
4. [Post-Install Setup: LazyVim](#4-post-install-setup-lazyvim)
5. [Day-to-Day Usage](#5-day-to-day-usage)
6. [Adding a New Host (e.g., ThinkPad 2026)](#6-adding-a-new-host-eg-thinkpad-2026)
7. [Key Design Decisions](#7-key-design-decisions)
8. [Keyboard Shortcuts Reference](#8-keyboard-shortcuts-reference)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. Philosophy: Separation of Concerns

This flake is split into three layers. Understanding the boundary between them is the key to extending the config cleanly.

```
┌─────────────────────────────────────────────────────────────┐
│  Layer 1 — HARDWARE   (hosts/<machine>/default.nix)         │
│                                                             │
│  What changes per machine:                                  │
│  • Bootloader (GRUB legacy vs systemd-boot/EFI)             │
│  • GPU driver (modesetting/Intel vs NVIDIA vs AMD)          │
│  • Filesystem layout (/dev/sda1 vs /dev/nvme0n1p1)          │
│  • Kernel version / params                                  │
│  • CPU-specific flags (no-AVX for Core2, AVX-512 for 2026)  │
│  • Power management profile (TLP for old hw, auto-cpufreq)  │
│  • Hostname, network interface names                        │
│  • User declarations (initialPassword only)                 │
└─────────────────┬───────────────────────────────────────────┘
                  │ imports
┌─────────────────▼───────────────────────────────────────────┐
│  Layer 2 — SYSTEM / SHARED  (modules/desktop/*.nix)         │
│                                                             │
│  What is shared across all machines:                        │
│  • X11 / display manager                                    │
│  • Window manager (bspwm)                                   │
│  • System fonts                                             │
│  • Audio daemon (PulseAudio / PipeWire)                     │
│  • Desktop utilities (picom, feh, dunst)                    │
│  • Security / polkit                                        │
└─────────────────┬───────────────────────────────────────────┘
                  │ home-manager.users.<name>
┌─────────────────▼───────────────────────────────────────────┐
│  Layer 3 — HOME   (modules/home/<user>.nix)                 │
│                                                             │
│  What is per-user, host-independent:                        │
│  • Terminal (urxvt) configuration                           │
│  • Editor (Neovim + LazyVim via out-of-store symlink)       │
│  • Shell (bash aliases, env vars, completions)              │
│  • Rofi, bspwm rules, sxhkd keybindings                    │
│  • Polybar config                                           │
│  • User-level packages (Zen Browser, ripgrep, etc.)         │
└─────────────────────────────────────────────────────────────┘
```

**The rule of thumb:** If something would be the same on any machine you own, it belongs in Layer 2 or 3. If it would break or need tweaking on a different laptop, it belongs in Layer 1.

---

## 2. Repository Structure

```
.
├── flake.nix                        # Inputs + mkHost helper
├── flake.lock                       # Pinned input revisions
│
├── hosts/
│   └── inspiron1545/
│       └── default.nix              # Hardware config: GRUB, Intel GMA, Core2
│
└── modules/
    ├── desktop/
    │   └── bspwm.nix                # Shared: X11, bspwm, fonts, picom, audio
    └── home/
        └── kareem.nix               # User: urxvt, LazyVim, rofi, polybar, sxhkd
```

---

## 3. First-Time Installation

### Prerequisites

Boot from a NixOS 23.11+ ISO (or any unstable ISO). The machine needs internet access.

### Step 1 — Partition the disk

```bash
# Using gdisk for MBR (legacy BIOS) — adjust sizes to your disk
fdisk /dev/sda

# Recommended layout for a ~250 GB disk:
#   /dev/sda1   ext4   240G   /
#   /dev/sda2   swap     8G   swap
```

Format and mount:

```bash
mkfs.ext4 /dev/sda1
mkswap    /dev/sda2
swapon    /dev/sda2
mount     /dev/sda1 /mnt
```

### Step 2 — Clone this repo

```bash
nix-shell -p git
git clone https://github.com/YOUR_REPO/nixos-retro-modern /mnt/etc/nixos
```

### Step 3 — Verify hardware paths

Open `/mnt/etc/nixos/hosts/inspiron1545/default.nix` and confirm:

| Option | Default | Your value |
|--------|---------|------------|
| `boot.loader.grub.device` | `/dev/sda` | run `lsblk` |
| `fileSystems."/".device` | `/dev/sda1` | your root partition |
| `swapDevices` | `/dev/sda2` | your swap partition |
| `modules/home/kareem.nix` → `interface` | `wlp3s0` | run `ip link` |

### Step 4 — Install

```bash
nixos-install --flake /mnt/etc/nixos#inspiron1545
```

When prompted for the root password, it will be set to `k` via `initialPassword`. You can change it after boot with `passwd`.

### Step 5 — Reboot

```bash
reboot
```

Log in as `kareem` with password `k`. You'll land in LightDM; select **bspwm** as the session.

---

## 4. Post-Install Setup: LazyVim

Because Neovim config is managed **out-of-store**, NixOS does not pre-populate `~/.config/nvim`. You do this once manually:

```bash
# 1. Clone the LazyVim starter into the source directory
git clone https://github.com/LazyVim/starter ~/.config/nvim-src

# 2. (Optional) Remove the upstream .git and start your own repo
rm -rf ~/.config/nvim-src/.git
cd ~/.config/nvim-src && git init && git add -A && git commit -m "init"

# 3. Home Manager has already created the symlink:
#    ~/.config/nvim -> /home/kareem/.config/nvim-src
#    Confirm with:
ls -la ~/.config/nvim

# 4. Launch Neovim — LazyVim bootstraps itself automatically
nvim
```

From this point on, you can edit any file under `~/.config/nvim-src/` (e.g., `lua/plugins/`, `lua/config/keymaps.lua`) and the changes take effect immediately on the next `nvim` launch — **no `nixos-rebuild` needed**.

---

## 5. Day-to-Day Usage

### Rebuilding the system

```bash
# From anywhere:
rebuild
# (alias for: sudo nixos-rebuild switch --flake /etc/nixos#inspiron1545)

# Or explicitly:
sudo nixos-rebuild switch --flake /etc/nixos#inspiron1545

# Dry-run to see what would change:
sudo nixos-rebuild dry-activate --flake /etc/nixos#inspiron1545
```

### Updating inputs

```bash
cd /etc/nixos

# Update all inputs (nixpkgs, home-manager, zen-browser):
nix flake update

# Update a single input:
nix flake update nixpkgs

# Then rebuild:
rebuild
```

### Garbage collection

The Nix store grows over time. Clean it manually or let the weekly GC cron handle it:

```bash
# Delete generations older than 2 weeks and run GC:
sudo nix-collect-garbage --delete-older-than 14d

# Remove all but the current generation (aggressive):
sudo nix-collect-garbage -d
```

---

## 6. Adding a New Host (e.g., ThinkPad 2026)

This is the primary extension path the architecture is designed for. Follow these steps:

### Step 1 — Create the host directory

```bash
mkdir -p /etc/nixos/hosts/thinkpad-2026
```

### Step 2 — Write the hardware config

Create `/etc/nixos/hosts/thinkpad-2026/default.nix`. Model it on the Inspiron config but change the hardware-specific sections:

```nix
# hosts/thinkpad-2026/default.nix
{ config, pkgs, inputs, ... }:

{
  imports = [
    ../../modules/desktop/bspwm.nix          # same shared desktop
    {
      home-manager.users.kareem =
        import ../../modules/home/kareem.nix; # same home config!
    }
  ];

  # ── Boot — UEFI / systemd-boot (modern laptops) ──────────────────────────
  boot.loader.systemd-boot.enable      = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Modern kernel for 2026 hardware
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # ── Filesystem (NVMe) ────────────────────────────────────────────────────
  fileSystems."/" = {
    device = "/dev/nvme0n1p2";
    fsType = "ext4";
    options = [ "noatime" ];
  };
  fileSystems."/boot" = {
    device = "/dev/nvme0n1p1";
    fsType = "vfat";
  };

  # ── GPU — AMD (example for a Ryzen ThinkPad) ────────────────────────────
  services.xserver.videoDrivers = [ "amdgpu" ];
  hardware.opengl = {
    enable        = true;
    driSupport    = true;
    driSupport32Bit = true;         # Steam / 32-bit games
    extraPackages = with pkgs; [ mesa.drivers rocm-opencl-icd ];
  };

  # ── CPU — enable AVX/AVX2 optimised Zen Browser build ───────────────────
  # Override the home module's package for this host only if desired:
  # home-manager.users.kareem = { ... };
  # Or: replace generic with the avx2 package in zen-browser flake.

  networking.hostName = "thinkpad-2026";
  # ... rest of network, locale, users (same pattern as Inspiron)

  users.users.root    = { initialPassword = "k"; };
  users.users.kareem  = {
    isNormalUser    = true;
    initialPassword = "k";
    extraGroups     = [ "wheel" "networkmanager" "audio" "video" ];
  };

  system.stateVersion = "24.05";
}
```

### Step 3 — Register the host in flake.nix

In `flake.nix`, inside `nixosConfigurations`, uncomment or add:

```nix
thinkpad-2026 = mkHost {
  hostModule = ./hosts/thinkpad-2026/default.nix;
};
```

### Step 4 — Build and switch

```bash
# On the ThinkPad, after cloning the repo to /etc/nixos:
sudo nixos-rebuild switch --flake /etc/nixos#thinkpad-2026
```

### What you get for free

Because `kareem.nix` is shared, the ThinkPad immediately has:
- The same LazyVim out-of-store Neovim setup
- The same urxvt colors and font config
- The same sxhkd keybindings
- The same Polybar layout
- Zen Browser (you can swap `generic` for the AVX2 build on the ThinkPad)

**You changed zero lines in the shared modules.** That's the payoff of the three-layer architecture.

---

## 7. Key Design Decisions

### Why `mkOutOfStoreSymlink` for Neovim?

Standard Nix home-manager config would copy Lua files into the immutable Nix store. Every change to a plugin spec would require `nixos-rebuild switch` (slow) and wouldn't survive a `nix-collect-garbage`. The out-of-store symlink strategy:

- Keeps `~/.config/nvim` writable at all times
- Lets LazyVim manage its own plugin lockfile (`lazy-lock.json`) normally
- Means you can iterate on keymaps and plugin configs in seconds, not minutes
- The only thing Nix manages is the Neovim binary and its runtime dependencies

### Why the generic (non-AVX) Zen Browser build?

The Inspiron 1545's Pentium T4200 and Core2 Duo T6x00 CPUs predate AVX. The standard Zen Browser binary uses AVX intrinsics and will raise an `Illegal instruction` signal on these CPUs. The `generic` package from the `youwen5/zen-browser-flake` is compiled with only SSE4.2, which these chips support.

On a 2026 ThinkPad you can switch to the `default` package for full AVX2 performance.

### Why GRUB2 + legacy BIOS on the Inspiron?

The Inspiron 1545's firmware is a classic Phoenix BIOS with no UEFI. `systemd-boot` requires EFI. GRUB2 with `device = "/dev/sda"` writes the MBR bootloader and is the correct choice for this machine.

### Why LTS kernel (6.6)?

The GMA 4500M GPU and Broadcom WiFi chips on the Inspiron have the most stable driver support on the 6.6 LTS kernel. The `linux_latest` kernel occasionally drops or moves legacy DRM paths that break the GMA driver.

### Why PulseAudio over PipeWire?

PipeWire is excellent but adds complexity (wireplumber session management) that has a higher chance of audio regression on old Intel HDA chips. PulseAudio has decade-long compatibility with the ALC268 codec found in the Inspiron 1545. Switching to PipeWire is a one-line change if desired.

---

## 8. Keyboard Shortcuts Reference

All keybindings are defined in `modules/home/kareem.nix` under `services.sxhkd`.

| Shortcut | Action |
|----------|--------|
| `Super + Enter` | Open urxvt terminal |
| `Super + d` | Rofi application launcher |
| `Super + h/j/k/l` | Focus window left/down/up/right |
| `Super + Shift + h/j/k/l` | Move window left/down/up/right |
| `Super + 1–9` | Switch to desktop 1–9 |
| `Super + Shift + 1–9` | Send window to desktop 1–9 |
| `Super + Shift + q` | Close focused window |
| `Super + f` | Toggle fullscreen |
| `Super + m` | Toggle monocle layout |
| `Super + Shift + r` | Restart bspwm |
| `Super + Print` | Screenshot → ~/Pictures/ |
| `XF86MonBrightness{Up,Down}` | Screen brightness ±5% |
| `XF86Audio{Raise,Lower}Volume` | Volume ±5% |
| `XF86AudioMute` | Toggle mute |

---

## 9. Troubleshooting

### Screen is blank after LightDM login

The GMA 4500 can fail to initialize if the compositor starts too fast. Edit `bspwmrc` startup:

```bash
# In modules/home/kareem.nix, change picom startup to:
"sleep 1 && picom --backend xrender --no-fading-openclose &"
```

### Zen Browser shows "Illegal instruction"

You are on a pre-AVX CPU and somehow got the AVX build. Confirm the package:

```bash
nix eval .#nixosConfigurations.inspiron1545.config.home-manager.users.kareem.home.packages
```

It should reference `zen-browser.packages.x86_64-linux.generic`. If it shows `default`, check `kareem.nix`.

### Wi-Fi not detected

The Inspiron 1545 shipped with Broadcom BCM4312. Add to `hosts/inspiron1545/default.nix`:

```nix
hardware.enableRedistributableFirmware = true;
boot.extraModulePackages = [ config.boot.kernelPackages.broadcom_sta ];
networking.wireless.interfaces = [ "wlan0" ];
```

### `nixos-rebuild` fails with "attribute missing: generic"

The `zen-browser` flake input may not have been fetched. Run:

```bash
nix flake update zen-browser
sudo nixos-rebuild switch --flake /etc/nixos#inspiron1545
```

### Home Manager activation fails on first run

If this is a fresh install and `~/.config/nvim-src` does not exist yet, Home Manager will create a broken symlink at `~/.config/nvim`. This is harmless — follow [Section 4](#4-post-install-setup-lazyvim) to populate it. Neovim will work normally after that.

### Polybar not starting

Confirm your wireless interface name matches the `module/network` config in `kareem.nix`:

```bash
ip link show
# Look for wlp* or wlan*
```

Update the `interface` field in `kareem.nix` and rebuild.
