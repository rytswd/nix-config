{
  config,
  pkgs,
  lib,
  self,
  ...
}:

{
  imports = [
    ###----------------------------------------
    ##  Boot
    #------------------------------------------
    "${self}/nixos-config/modules/boot"
    "${self}/nixos-config/modules/boot/limine.nix"
    # Secure Boot is wired via `nixos-config/modules/boot/secure-boot.nix`.
    # On a fresh install, comment that import out for the first boot so keys
    # can be enrolled with the firmware in Setup Mode (see the header of
    # secure-boot.nix), then re-add it.
    "${self}/nixos-config/modules/boot/secure-boot.nix"

    ###----------------------------------------
    ##  Filesystem
    #------------------------------------------
    "${self}/nixos-config/modules/filesystem/zfs.nix"

    ###----------------------------------------
    ##  Desktop session
    #------------------------------------------
    "${self}/nixos-config/modules/login-manager/sddm"
    # Publishes ryota's ~/.face as the login avatar (leaf, like devices/yubikey).
    "${self}/nixos-config/modules/login-manager/user-avatar.nix"
    "${self}/nixos-config/modules/window-manager"
    "${self}/nixos-config/modules/desktop-environment"
    "${self}/nixos-config/modules/desktop-environment/dconf.nix"

    ###----------------------------------------
    ##  Cross-host shared bundles
    #------------------------------------------
    "${self}/nixos-config/modules/core"
    "${self}/nixos-config/modules/workstation"
    "${self}/nixos-config/modules/appearance"
    "${self}/nixos-config/modules/media"
    "${self}/nixos-config/modules/security"
    "${self}/nixos-config/modules/vpn"
    "${self}/nixos-config/modules/flatpak"

    ###----------------------------------------
    ##  Devices
    #------------------------------------------
    "${self}/nixos-config/modules/devices"
    "${self}/nixos-config/modules/devices/librepods.nix"
    "${self}/nixos-config/modules/devices/yubikey.nix"

    ###----------------------------------------
    ##  Machine specific
    #------------------------------------------
    "${self}/nixos-config/modules/machine-specific/laptop.nix"
    "${self}/nixos-config/modules/machine-specific/asus.nix"
    "${self}/nixos-config/modules/machine-specific/asus-webcam.nix"
  ];

  ###========================================
  ##   Other specific configurations
  #==========================================

  ###----------------------------------------
  ##   Login screen avatar
  #------------------------------------------
  # Publish ryota's ~/.face to /var/lib/AccountsService/icons/ryota so the SDDM
  # taketomi theme renders it instead of the initial-letter tile. Mechanism and
  # rationale live in login-manager/user-avatar.nix.
  loginManager.avatar.user = "ryota";

  ###----------------------------------------
  ##   YubiKey setup
  #------------------------------------------
  # Re-run the home-manager `yk-git-update.service` for this user when a
  # YubiKey is plugged/unplugged.
  devices.yubikey.user = "ryota";

  ###----------------------------------------
  ##   Dual boot
  #------------------------------------------
  # Dual-boot workaround: Limine's efibootmgr detection breaks with ZFS root
  # + separate Windows ESP. Skip efibootmgr and install to UEFI fallback path.
  boot.loader.efi.canTouchEfiVariables = lib.mkForce false;
  # NOTE: I tried adding EFI chainloading entry for Windows, but BitLocker was
  # very peculiar about the TPM measurement and couldn't get it to load up. Now
  # with Limine having the full Secure Boot, I can simply fall back to use
  # Windows Boot Manager from BIOS, and that's good enough for me.
  # boot.loader.limine.extraEntries = ''
  #   /Windows Boot Manager (bootmgfw)
  #   protocol: efi
  #   # hdd(drive:partition) - both 1-based, so first disk, first partition.
  #   # Windows is on partition 1, Limine is on partition 7.
  #   image_path: hdd(1:1):/EFI/Microsoft/Boot/bootmgfw.efi
  # '';

  ###----------------------------------------
  ##   Machine specific
  #------------------------------------------
  # Webcam sometimes fails to come up.
  # Webcam address on this device is taken by
  #
  #     readlink -f /sys/bus/usb/devices/usb1 | xargs dirname | xargs basename
  rytswd.services.fix-webcam-resume.pciAddress = "0000:c4:00.4";

  # Replace Copilot key to act as right ctrl key. Note how this does replace
  # the key F23 to Ctrl_R, but the Copilot key also has extra modifiers
  # associated. Binding any Copilot key associated mapping needs to specify all
  # of those keys, meaning Alt_L, Ctrl_R, and Shift_L.
  # The evdev input address is taken from evtest
  #
  #     ❯ sudo evtest /dev/input/event7
  #     Input driver version is 1.0.1
  #     Input device ID: bus 0x3 vendor 0xb05 product 0x1a30 version 0x110
  #     Input device name: "Asus Keyboard"
  services.udev.extraHwdb = ''
    evdev:input:b0003v0B05p1A30*
     KEYBOARD_KEY_70072=rightctrl
  '';

  # Closing the cover while already suspended must not wake the machine.
  #
  # In s2idle, the EC raises IRQ 1 (the i8042 PS/2 keyboard port) together
  # with its SCI on lid and other EC events, and the kernel arms the i8042
  # keyboard port as a wake source by default on s2idle machines. That IRQ
  # alone wakes the machine before the lid event is even looked at. With it
  # disarmed, the EC event is handled in place: the ACPI lid driver only
  # signals wakeup when the lid *opens*, so a close goes straight back to
  # sleep. The same IRQ was behind the unprompted overnight wakes with the
  # cover closed, from other EC events.
  #
  # Nothing useful is lost: the port is the EC's emulated keyboard, which
  # carries no key input here (the folio keyboard is USB). Lid open (EC ->
  # ACPI lid), the power key (GPIO 0) and folio keys (USB) still wake.
  #
  # NOTE: Disabling USB wake for the folio keyboard (0b05:1a30), the usual
  # advice for this symptom, does not help -- the folio sends nothing on close.
  #
  # Check what woke the machine with:
  #
  #     echo 1 | sudo tee /sys/power/pm_debug_messages
  #     # suspend and resume, then
  #     sudo dmesg | grep -E 'Triggering wakeup|ACPI: PM:'
  #
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="serio", ATTR{description}=="i8042 KBD port", ATTR{power/wakeup}="disabled"
  '';

  ###----------------------------------------
  ##   Other
  #------------------------------------------
  # NOTE: This should match the name used for nixosConfigurations, so that nh
  # tool can automatically find the right target.
  networking.hostName = "asus-rog-flow-z13-2025";
  # NOTE: Needed for ZFS. Randomly generated.
  networking.hostId = "3700fa4a";

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?
}
