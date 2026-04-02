# modules/home/kareem.nix
#
# Home-Manager layer — everything that lives in /home/kareem.
# Concerns: dotfiles, user packages, shell config, editor, terminal.
# This module is host-agnostic: it works on the Inspiron AND a future ThinkPad.
{ config, pkgs, lib, inputs, ... }:

{
  home = {
    username    = "kareem";
    homeDirectory = "/home/kareem";
    stateVersion = "24.05";

    # ── User-level packages ─────────────────────────────────────────────────
    packages = with pkgs; [
      # Browser — non-AVX generic build for pre-AVX2 CPUs
      inputs.zen-browser.packages.${pkgs.system}.generic

      # Utilities
      ripgrep
      fd
      bat
      eza        # modern ls
      fzf
      zoxide
      unzip
      p7zip
      imagemagick

      # Neovim runtime deps (LazyVim plugins use these)
      nodejs_20  # mason.nvim installers
      cargo      # rust-based tools (stylua, etc.)
      python3
      lazygit
      tree-sitter
    ];
  };

  # ── Neovim — LazyVim, out-of-store strategy ─────────────────────────────
  #
  # We do NOT manage Lua files through the Nix store. Instead we symlink
  # ~/.config/nvim → a real directory outside the store so you can edit
  # init.lua and plugin specs without running `nixos-rebuild`.
  #
  # SETUP STEPS (first time):
  #   1. Clone LazyVim starter:
  #        git clone https://github.com/LazyVim/starter ~/.config/nvim
  #   2. Remove the .git folder and start your own repo, or keep it.
  #   3. Launch `nvim` — LazyVim bootstraps itself via lazy.nvim.
  #
  # The symlink is managed by Home Manager; the *contents* are yours to edit.
  programs.neovim = {
    enable        = true;
    defaultEditor = true;
    viAlias       = true;
    vimAlias      = true;

    # Core runtime tools Neovim/LazyVim expect on PATH
    extraPackages = with pkgs; [
      gcc                # treesitter compilation
      gnumake
      cmake
      lua-language-server
      nil                # Nix LSP
      stylua
      shfmt
      nodePackages.prettier
      ripgrep
      fd
    ];
  };

  # Out-of-store symlink: HM manages the link, you manage the files.
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "/home/kareem/.config/nvim-src";
  # After HM activation, create nvim-src and clone LazyVim starter there:
  #   mv ~/.config/nvim ~/.config/nvim-src   (if already exists)
  #   # OR: git clone https://github.com/LazyVim/starter ~/.config/nvim-src

  # ── Terminal — rxvt-unicode (urxvt) ─────────────────────────────────────
  programs.urxvt = {
    enable = true;

    # True Xft font with a Nerd Font for icon glyphs
    fonts = [
      "xft:JetBrainsMono Nerd Font:size=10:antialias=true:hinting=true"
      "xft:Hack Nerd Font:size=10"
    ];

    extraConfig = {
      # ── Color scheme: dark base16 ───────────────────────────────────────
      "background"         = "#0d0d0d";
      "foreground"         = "#d4d4d4";
      "cursorColor"        = "#d4d4d4";
      "color0"             = "#1e1e1e";   # black
      "color1"             = "#f44747";   # red
      "color2"             = "#6a9955";   # green
      "color3"             = "#d7ba7d";   # yellow
      "color4"             = "#569cd6";   # blue
      "color5"             = "#c586c0";   # magenta
      "color6"             = "#4ec9b0";   # cyan
      "color7"             = "#d4d4d4";   # white
      "color8"             = "#555555";   # bright black
      "color9"             = "#f44747";
      "color10"            = "#6a9955";
      "color11"            = "#d7ba7d";
      "color12"            = "#569cd6";
      "color13"            = "#c586c0";
      "color14"            = "#4ec9b0";
      "color15"            = "#ffffff";

      # ── Rendering ───────────────────────────────────────────────────────
      "depth"              = "32";        # 32-bit for transparency support
      "alpha"              = "1";
      "scrollBar"          = "false";
      "letterSpace"        = "-1";
      "lineSpace"          = "2";
      "internalBorder"     = "8";

      # ── Behaviour ───────────────────────────────────────────────────────
      "saveLines"          = "10000";
      "secondaryScreen"    = "1";
      "secondaryScroll"    = "0";
      "urgentOnBell"       = "true";
      "visualBell"         = "false";

      # Perl extensions
      "perl-ext-common"    = "default,matcher,selection-to-clipboard";
      "url-launcher"       = "zen-browser";
      "matcher.button"     = "1";

      # ── 256-colour support ───────────────────────────────────────────────
      # urxvt has 256-colour support compiled in; TERM is set below.
    };
  };

  # Force correct TERM so applications see 256 colours
  home.sessionVariables = {
    TERM       = "rxvt-unicode-256color";
    EDITOR     = "nvim";
    VISUAL     = "nvim";
    BROWSER    = "zen-browser";
  };

  # ── Shell — Bash with sensible defaults ─────────────────────────────────
  programs.bash = {
    enable = true;
    enableCompletion = true;

    shellAliases = {
      ls   = "eza --icons";
      ll   = "eza -lah --icons";
      cat  = "bat --style=plain";
      grep = "grep --color=auto";
      rebuild = "sudo nixos-rebuild switch --flake /etc/nixos#inspiron1545";
    };

    initExtra = ''
      # zoxide (smarter cd)
      eval "$(zoxide init bash)"

      # fzf keybindings
      source ${pkgs.fzf}/share/fzf/key-bindings.bash
      source ${pkgs.fzf}/share/fzf/completion.bash
    '';
  };

  # ── Rofi ────────────────────────────────────────────────────────────────
  programs.rofi = {
    enable = true;
    theme  = "gruvbox-dark";
    font   = "JetBrainsMono Nerd Font 11";
    extraConfig = {
      modi            = "run,drun,window";
      show-icons      = true;
      display-drun    = " Apps";
      display-run     = " Run";
      display-window  = " Windows";
    };
  };

  # ── bspwm config ────────────────────────────────────────────────────────
  xsession.windowManager.bspwm = {
    enable = true;
    settings = {
      border_width         = 2;
      window_gap           = 8;
      split_ratio          = 0.52;
      borderless_monocle   = true;
      gapless_monocle      = true;
      focused_border_color = "#569cd6";
      normal_border_color  = "#1e1e1e";
    };
    startupPrograms = [
      "sxhkd"
      "polybar main &"
      "picom --backend xrender --no-fading-openclose &"
      "feh --bg-scale ~/.config/wallpaper.jpg"
      "dunst &"
    ];
  };

  # ── sxhkd keybindings ───────────────────────────────────────────────────
  services.sxhkd = {
    enable = true;
    keybindings = {
      # Terminal
      "super + Return"         = "urxvt";
      # App launcher
      "super + d"              = "rofi -show drun";
      # Window management
      "super + {h,j,k,l}"     = "bspc node -f {west,south,north,east}";
      "super + shift + {h,j,k,l}" = "bspc node -s {west,south,north,east}";
      "super + {1-9,0}"        = "bspc desktop -f '^{1-9,10}'";
      "super + shift + {1-9,0}" = "bspc node -d '^{1-9,10}'";
      "super + shift + q"      = "bspc node -c";
      "super + shift + r"      = "bspc wm -r";
      "super + m"              = "bspc desktop -l next";
      "super + f"              = "bspc node -t ~fullscreen";
      # Brightness / volume (acpi / pulseaudio)
      "XF86MonBrightnessUp"   = "brightnessctl set +5%";
      "XF86MonBrightnessDown" = "brightnessctl set 5%-";
      "XF86AudioRaiseVolume"  = "pactl set-sink-volume @DEFAULT_SINK@ +5%";
      "XF86AudioLowerVolume"  = "pactl set-sink-volume @DEFAULT_SINK@ -5%";
      "XF86AudioMute"         = "pactl set-sink-mute @DEFAULT_SINK@ toggle";
      # Screenshot
      "super + Print"         = "scrot ~/Pictures/screenshot_%Y%m%d_%H%M%S.png";
    };
  };

  # ── Polybar ─────────────────────────────────────────────────────────────
  services.polybar = {
    enable  = true;
    package = pkgs.polybar;
    script  = "polybar main &";

    config = {
      "bar/main" = {
        width            = "100%";
        height           = 24;
        background       = "#0d0d0d";
        foreground       = "#d4d4d4";
        font-0           = "JetBrainsMono Nerd Font:size=9;2";
        font-1           = "Font Awesome 6 Free:style=Solid:size=9;2";
        modules-left     = "bspwm";
        modules-center   = "date";
        modules-right    = "cpu memory battery network";
        separator        = " ";
        padding-left     = 1;
        padding-right    = 1;
        tray-position    = "right";
        tray-padding     = 2;
      };

      "module/bspwm" = {
        type                      = "internal/bspwm";
        label-focused             = "%name%";
        label-focused-background  = "#1e1e1e";
        label-focused-foreground  = "#569cd6";
        label-focused-padding     = 1;
        label-occupied            = "%name%";
        label-occupied-padding    = 1;
        label-empty               = "%name%";
        label-empty-foreground    = "#555555";
        label-empty-padding       = 1;
      };

      "module/date" = {
        type     = "internal/date";
        interval = 60;
        date     = "%a %b %d";
        time     = "%H:%M";
        label    = " %date%   %time%";
      };

      "module/cpu" = {
        type             = "internal/cpu";
        interval         = 2;
        format-prefix    = " ";
        format-prefix-foreground = "#d7ba7d";
        label            = "%percentage%%";
      };

      "module/memory" = {
        type             = "internal/memory";
        interval         = 2;
        format-prefix    = " ";
        format-prefix-foreground = "#6a9955";
        label            = "%percentage_used%%";
      };

      "module/battery" = {
        type             = "internal/battery";
        battery          = "BAT0";
        adapter          = "AC";
        full-at          = 98;
        label-charging   = " %percentage%%";
        label-discharging = " %percentage%%";
        label-full       = " Full";
      };

      "module/network" = {
        type             = "internal/network";
        interface        = "wlp3s0";    # adjust to your wireless interface
        interval         = 3;
        label-connected  = " %essid%";
        label-disconnected = " --";
      };
    };
  };

  # ── Git (sensible defaults) ──────────────────────────────────────────────
  programs.git = {
    enable    = true;
    userName  = "kareem";
    userEmail = "kareem@example.com"; # change this
  };

  # ── Allow unfree (Zen Browser binary) ───────────────────────────────────
  nixpkgs.config.allowUnfree = true;
}
