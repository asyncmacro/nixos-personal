# modules/desktop/bspwm.nix
#
# System layer — shared window-manager stack.
# Lives at the NixOS (system) level because X11, display managers,
# audio daemons, and fonts need root-level config.
# Any host that imports this gets the full desktop environment.
{ config, pkgs, lib, ... }:

{
  # ── X11 / Display ────────────────────────────────────────────────────────
  services.xserver = {
    enable = true;

    # bspwm is launched via xinitrc / startx — no display manager needed
    # for a minimal setup, but we keep lightdm available if desired.
    displayManager.lightdm = {
      enable     = true;
      background = "#0d0d0d";
      greeters.gtk.enable = true;
    };

    windowManager.bspwm.enable = true;

    # sxhkd is started by bspwm as its hotkey daemon
    # (configured per-user in Home Manager)
  };

  # ── Audio ────────────────────────────────────────────────────────────────
  sound.enable       = true;
  hardware.pulseaudio = {
    enable    = true;
    support32Bit = false; # 32-bit libs unnecessary on legacy hardware
  };

  # ── Fonts ────────────────────────────────────────────────────────────────
  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      # Monospace / terminal
      (nerdfonts.override { fonts = [ "JetBrainsMono" "Hack" ]; })
      jetbrains-mono
      hack-font

      # UI / Polybar / Rofi
      noto-fonts
      noto-fonts-cjk
      liberation_ttf

      # Icon font used by Polybar
      font-awesome
    ];

    fontconfig = {
      enable          = true;
      antialias       = true;
      hinting.enable  = true;
      hinting.style   = "slight";
      subpixel.rgba   = "rgb";        # standard LCD subpixel order
      defaultFonts = {
        monospace = [ "JetBrainsMono Nerd Font" "Hack" ];
        sansSerif = [ "Noto Sans" ];
        serif     = [ "Liberation Serif" ];
      };
    };
  };

  # ── Desktop-level packages ───────────────────────────────────────────────
  environment.systemPackages = with pkgs; [
    bspwm
    sxhkd
    rofi
    polybar
    picom           # compositor — helps with tearing on Intel GMA
    feh             # wallpaper setter
    dunst           # notification daemon
    xclip
    xdotool
    xorg.xrandr
    xorg.xset
    brightnessctl   # backlight control
    scrot           # screenshot
  ];

  # ── Picom (compositor) ───────────────────────────────────────────────────
  # picom is started from the user's bspwmrc.
  # Shadow/blur disabled — too heavy for GMA 4500.

  # ── Polkit (needed for NetworkManager applet, etc.) ──────────────────────
  security.polkit.enable = true;
}
