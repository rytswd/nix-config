{ pkgs, ... }:
let
  # NOTE: Temporary fix -- mozc 2.30 on the locked nixpkgs-unstable fails to
  # build: Qt 6.12's uic rejects the leading "::" in a custom widget class
  # name in dictionary_tool.ui (https://github.com/google/mozc/issues/1594).
  # Apply upstream's two-line fix to `mozc`, and hand that to `fcitx5-mozc`,
  # which bakes in mozc's server path.
  #
  # Why not take mozc from nixpkgs-master: nixpkgs fixed this by bumping
  # mozc / fcitx5-mozc to 3.35.6354 (NixOS/nixpkgs#531687), which is not in
  # nixpkgs-unstable yet, and an addon built against master would be loaded
  # into the unstable fcitx5 process -- two package sets in one address space.
  #
  # Remove this (back to plain `fcitx5-mozc`) once nixpkgs-unstable has
  # mozc >= 3.35.
  fcitx5-mozc-patched = pkgs.fcitx5-mozc.override {
    mozc = pkgs.mozc.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [
        (pkgs.fetchpatch {
          name = "mozc-qt6-12-compat.patch";
          url = "https://github.com/google/mozc/commit/29c082a64b577b661694148760a2ae19817beb57.patch";
          hash = "sha256-Gft1mnLPSMexDMg/PVhwjUVl9D9g1cVGvVNgFmpK168=";
        })
      ];
    });
  };
in
{
  i18n.inputMethod = {
    type = "fcitx5";
    enable = true;
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        fcitx5-mozc-patched
        fcitx5-gtk
        #   fcitx5-configtool
      ];

      settings = {
        # Corresponds to ~/.config/fcitx5/profile
        inputMethod = {
          GroupOrder = {
            "0" = "Main";
            "1" = "JP";
          };

          # Main keyboard layout which is US Dvorak
          "Groups/0" = {
            Name = "Main";
            "Default Layout" = "us-dvorak";
            DefaultIM = "keyboard-us-dvorak";
          };
          "Groups/0/Items/0".Name = "keyboard-us-dvorak";

          # Keyboard layout for Japanese typing
          "Groups/1" = {
            Name = "JP";
            "Default Layout" = "us";
            DefaultIM = "mozc";
          };
          "Groups/1/Items/0".Name = "mozc";
        };

        # Corresponds to ~/.config/fcitx5/conf/ directory
        addons = {
          quickphrase.globalSection = {
            TriggerKey = ""; # Disable this altogether.
            "Choose Modifier" = "None";
            Spell = true;
            FallbackSpellLanguage = "en";
          };
        };

        # Corresponds to ~/.config/fcitx5/config
        globalOptions = {
          Behavior = {
            ActiveByDefault = false;
          };
          "Hotkey/TriggerKeys" = {
            "0" = "";
          };
          "Hotkey/EnumerateGroupForwardKeys" = {
            "0" = "";
          };
          Hotkey = {
            EnumerateWithTriggerKeys = true;
            EnumerateSkipFirst = false;
            ModifierOnlyKeyTimeout = 250;
          };
        };
      };

      # Corresponds to ~/.local/share/fcitx5/themes/ directory
      themes = {
        mocha =
          let
            catppuccinThemes = pkgs.fetchFromGitHub {
              owner = "catppuccin";
              repo = "fcitx5";
              rev = "393845cf3ed0e0000bfe57fe1b9ad75748e2547f";
              hash = "sha256-ss0kW+ulvMhxeZKBrjQ7E5Cya+02eJrGsE4OLEkqKks=";
            };
            catppuccinTheme = "${catppuccinThemes}/src/catppuccin-mocha-mauve";
          in
          {
            # theme = ./theme.conf;
            theme = (builtins.readFile "${catppuccinTheme}/theme.conf");
            highlightImage = "${catppuccinTheme}/highlight.svg";
            panelImage = "${catppuccinTheme}/panel.svg";
          };
      };
      # Based on the above theem name, enable it with the below addon config.
      settings.addons.classicui.globalSection.Theme = "mocha";
    };
  };
}
