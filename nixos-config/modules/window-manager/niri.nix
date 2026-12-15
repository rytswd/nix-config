{
  pkgs,
  inputs,
  ...
}:

let
  # niri main from upstream's own flake rather than niri-flake's
  # `niri-unstable`, which is frozen at 2026-08-02 -- see the `niri-upstream`
  # input in flake.nix for why and when to switch back.
  niri-unstable = inputs.niri-upstream.packages.${pkgs.stdenv.hostPlatform.system}.niri;
in
{
  environment.systemPackages = [
    niri-unstable
  ];

  # NOTE: This can only be enabled once built with this stanza commented out.
  programs.niri = {
    enable = true;
    package = niri-unstable;
  };

  # Default to niri as the default session.
  services.displayManager.defaultSession = "niri";
}
