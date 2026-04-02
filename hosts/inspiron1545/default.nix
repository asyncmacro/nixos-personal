# hosts/inspiron1545/default.nix
#
# Hardware layer — everything specific to the Dell Inspiron 1545.
# Concerns: bootloader, kernel, chipset drivers, filesystem, users.
# Do NOT put desktop or home-manager config here.
{ config, pkgs, inputs, ... }:

{
  imports = [
    # ── Shared system modules ─────────────────────────────────────────────
    ../../modules/desktop/bspwm.nix

    # ── Home Manager users ────────────────────────────────────────────────
    {
      home-manager.users.kareem = import ../../modules/home/kareem.nix;
    }
  ];

  # ── Boot — Legacy BIOS (MBR / GRUB) ─────────────────────────────────────
  boot.loader.grub = {
    enable  = true;
    device  = "/dev/sda";   # change to your target drive if different
    version = 2;
  };
  boot.loader.efi.canTouchEfiVariables = false; # Legacy BIOS — no EFI

  # Kernel: LTS gives the best driver support for ~2009 Intel hardware
  boot.kernelPackages = pkgs.linuxPackages_6_6;

  # Quiet boot — less noise on old hardware
  boot.kernelParams = [ "quiet" "splash" ];

  # ── Filesystem ───────────────────────────────────────────────────────────
  fileSystems."/" = {
    device = "/dev/sda1";
    fsType = "ext4";
    options = [ "noatime" ]; # reduces SSD/HDD writes
  };

  swapDevices = [{ device = "/dev/sda2"; }];

  # ── Hardware ─────────────────────────────────────────────────────────────

  # Intel GMA 4500M / X4500 — open-source modesetting driver
  services.xserver = {
    videoDrivers        = [ "modesetting" ];
    useGlamourAccel     = false; # GMA 4500 has poor GL; disable glamour
    deviceSection       = ''
      Option "DRI" "2"
    '';
  };

  # Enable hardware acceleration (VA-API) for Intel
  hardware.opengl = {
    enable          = true;
    driSupport      = true;
    extraPackages   = with pkgs; [ intel-vaapi-driver libvdpau-va-gl ];
  };

  # Power management — critical on a 2009 laptop with aging battery
  services.tlp.enable  = true;
  services.acpid.enable = true;

  # ── Networking ───────────────────────────────────────────────────────────
  networking = {
    hostName            = "inspiron1545";
    networkmanager.enable = true;
  };

  # ── Locale / Time ────────────────────────────────────────────────────────
  time.timeZone      = "America/New_York"; # adjust as needed
  i18n.defaultLocale = "en_US.UTF-8";

  # ── System packages (machine-wide, not user-specific) ────────────────────
  environment.systemPackages = with pkgs; [
    git
    wget
    curl
    htop
    usbutils
    pciutils
    acpi
  ];

  # ── Users ────────────────────────────────────────────────────────────────
  users.mutablePasswords = true; # allow `passwd` post-install

  users.users.root = {
    initialPassword = "k";
  };

  users.users.kareem = {
    isNormalUser    = true;
    initialPassword = "k";
    extraGroups     = [ "wheel" "networkmanager" "audio" "video" ];
    shell           = pkgs.bash;
  };

  # ── Nix settings ─────────────────────────────────────────────────────────
  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store   = true;
    };
    gc = {
      automatic = true;
      dates     = "weekly";
      options   = "--delete-older-than 14d";
    };
  };

  system.stateVersion = "24.05";
}
