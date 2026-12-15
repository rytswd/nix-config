# Common home-manager integration settings, shared by every NixOS and
# nix-darwin host that embeds HM in the system build. Hosts import this
# right after the HM module line and only declare the user -> profile
# mapping:
#
#     home-manager.nixosModules.home-manager   # (or .darwinModules)
#     "${self}/shared/home-manager.nix"
#     { home-manager.users.ryota.imports = [ "${self}/user-config/ryota/<profile>.nix" ]; }
#
{
  self,
  inputs,
  nixpkgs-unstable,
  overlays,
  pkgs,
  ...
}:
{
  home-manager = {
    # Back up a pre-existing file instead of aborting the switch when
    # home-manager wants to write a path that already exists on disk (e.g. a
    # karabiner.json the app created, or GTK config).
    backupFileExtension = "backup";
    # Use the system's pkgs rather than home-manager's own nixpkgs.
    useGlobalPkgs = true;
    # Install user packages under /etc/profiles/per-user/$USER.
    useUserPackages = true;

    # NOTE: useGlobalPkgs would normally hand HM the system pkgs; the
    # explicit `pkgs` below takes precedence, pointing HM at
    # nixpkgs-unstable regardless of what the system tracks (stable on the
    # NixOS hosts, unstable on darwin -- where this import is equivalent to
    # the global pkgs, kept anyway so all hosts share one wiring). The
    # config flags mirror the standalone mkHome wiring in flake.nix so
    # embedded and standalone switches see the same package set.
    extraSpecialArgs = {
      inherit self inputs;
      # NOTE: Without this, HM modules get the *system* lib (stable on the
      # NixOS hosts) next to the unstable `pkgs` below, and any module that
      # loads a file from `pkgs.path` with that lib breaks once the two
      # drift -- e.g. HM's modular services imports unstable's
      # lib/services/lib.nix, which needs `lib.importService` (absent in
      # 26.05). Hand HM the unstable lib, extended with `lib.hm` the same way
      # HM does it, so embedded and standalone evaluate against one lib.
      lib = import "${inputs.home-manager}/modules/lib/stdlib-extended.nix" nixpkgs-unstable.lib;
      pkgs = import nixpkgs-unstable {
        # Target platform comes from the system pkgs -- no separate
        # `system` plumbing through specialArgs needed.
        inherit (pkgs.stdenv.hostPlatform) system;
        config = {
          allowUnfree = true;
          allowUnsupportedSystem = true;
        };
        overlays = overlays;
      };
    };
  };
}
