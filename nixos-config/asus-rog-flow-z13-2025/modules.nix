# The machine's module list, split out so it can be evaluated two ways:
# built here as a plain nixosSystem (./default.nix), or wrapped by another
# flake that adds modules of its own -- e.g. a clan inventory contributing
# mesh membership. Keeping the list in one place means both paths build the
# same machine, and neither can drift from the other.
{
  self,
  nixpkgs,
  nixpkgs-unstable,
  home-manager,
  system,
  overlays,
  inputs,
  ...
}:
[
    ###----------------------------------------
    ##  Disk setup
    #------------------------------------------
    # disko defines the partition and filesystem setup.
    inputs.disko.nixosModules.disko
    inputs.disko-zfs.nixosModules.default
    # I'm choosing to support dual boot.
    ./disko-dual-boot.nix
    # ./disko-nixos-only.nix

    # Impermanence makes the whole disk ephemeral unless otherwise specified.
    inputs.impermanence.nixosModules.impermanence
    "${self}/nixos-config/modules/nix-impermanence.nix"

    # The dedicated ZFS cache dataset (see disko-*.nix) mounts at
    # /home/ryota/.cache. A freshly-provisioned dataset root is owned
    # root:root, so without this the user cannot write their own cache
    # (rsync / apps fail with EACCES). tmpfiles runs after local-fs.target,
    # i.e. after the dataset is mounted, so this fixes the mounted root.
    {
      systemd.tmpfiles.rules = [
        "d /home/ryota/.cache 0755 ryota users -"
      ];
    }

    # Impermanence mounts persisted directories inside these two datasets, so
    # they have to be up before it runs. It asserts this since January 2026.
    {
      fileSystems."/home".neededForBoot = true;
      fileSystems."/home/ryota/.cache".neededForBoot = true;
    }

    ###----------------------------------------
    ##  Third party solutions
    #------------------------------------------
    inputs.sops-nix.nixosModules.sops
    inputs.niri.nixosModules.niri
    # inputs.cosmic.nixosModules.default

    ###----------------------------------------
    ##  Extra configuration
    #------------------------------------------
    # Extra modules based on private setup.
    # inputs.nix-config-private.nixos-modules.work

    ###----------------------------------------
    ##  Main configuration
    #------------------------------------------
    # Adjust Nix and Nixpkgs related flags before proceeding.
    "${self}/nixos-config/modules/nix-base.nix"
    # hardware.nix has some hardware specific configuration for this device.
    ./hardware.nix
    # configuration.nix pulls in various modules to achieve similar
    # configuration across machines.
    ./configuration.nix

    ###----------------------------------------
    ##  User Setup
    #------------------------------------------
    # Create users.
    "${self}/user-config/admin/create.nix"
    "${self}/user-config/ryota/create.nix"
    "${self}/user-config/ryota/remote-access.nix"

    inputs.nix-config-private.nixosModules.users

    # Set up home-manager and users.
    home-manager.nixosModules.home-manager
    "${self}/shared/home-manager.nix"
    {
      home-manager.users.admin.imports = [
        # Impermanence setup enabled for this device.
        "${self}/user-config/admin/persist-impermanence.nix"
        "${self}/user-config/admin/nixos.nix"
      ];
      home-manager.users.ryota.imports = [
        # Impermanence setup enabled for this device.
        "${self}/user-config/ryota/persist-impermanence.nix"
        "${self}/user-config/ryota/nixos.nix"
      ];
    }
  ]
