{ pkgs, ... }:
{
  programs.obs-studio = {
    enable = true;
    plugins =
      let
        # NOTE: I used to have the below custom setup before this PR was merged:
        # https://github.com/NixOS/nixpkgs/pull/391725
        # obs-advanced-masks = pkgs.callPackage ./obs-advanced-masks.nix {};

        # NOTE: Temporary fix -- obs-advanced-masks 1.1.0 fails to build with
        # GCC 16 on the locked nixpkgs-unstable: under C23, `strrchr` on a
        # `const char *` returns `const char *`, so the plugin's
        # `char *pos = strrchr(file_name, '/')` trips -Werror. Demote only
        # that diagnostic back to a warning; the generated code is unchanged.
        # Remove once nixpkgs' obs-advanced-masks builds again.
        obs-advanced-masks-patched = pkgs.obs-studio-plugins.obs-advanced-masks.overrideAttrs (old: {
          env = (old.env or { }) // {
            NIX_CFLAGS_COMPILE = "-Wno-error=discarded-qualifiers";
          };
        });
      in
      [
        pkgs.obs-studio-plugins.obs-gradient-source
        pkgs.obs-studio-plugins.obs-composite-blur
        pkgs.obs-studio-plugins.obs-3d-effect
        pkgs.obs-studio-plugins.obs-source-clone
        pkgs.obs-studio-plugins.obs-move-transition
        obs-advanced-masks-patched

        # Custom
        # obs-advanced-masks
      ];
  };
}
