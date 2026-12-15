{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:

let
  emacsPkgs = pkgs.extend inputs.emacs-overlay.overlays.default;
  emacsFromOverlay = inputs.emacs-overlay.${pkgs.stdenv.hostPlatform.system};
in
{
  # Actual Emacs configurations are not managed in Nix, and is managed in a
  # separate repository as of writing. This is because I like the fast
  # feedback loop using Elpaca, and the packages installed here are those that
  # need extra steps configuring using Elpaca.

  home.packages =
    let
      ###----------------------------------------
      ##   Elisp
      #------------------------------------------
      extraPackages = (
        epkgs: with epkgs; [
          vterm
          jinx
          pdf-tools
          mu4e
          eglot-booster
          # all-the-icons # TODO: This still requires a manual "install".

          # NOTE: I have my own treesitter grammars
          # treesit-grammars.with-all-grammars
          inputs.treesitter-grammars.packages.${pkgs.stdenv.hostPlatform.system}.emacs-treesit-grammars
        ]
      );
      withPackages = emacs: emacs.pkgs.withPackages extraPackages;

      ###----------------------------------------
      ##   For NixOS
      #------------------------------------------
      emacs-nixos-override-attrs = {
        withPgtk = true;
        withNativeCompilation = true;
        withSQLite3 = true;
        withTreeSitter = true;
        withWebP = true;
        # withImageMagick = true;
        # Ref: https://github.com/NixOS/nixpkgs/pull/344631
        # It looks like Emacs 30 is not compatible with the webkit2gtk.
        # withXwidgets = true;
      };
      withNixOSOverride = emacs: emacs.override emacs-nixos-override-attrs;
      withWrapper =
        emacs:
        pkgs.writeShellScriptBin "emacs-master" ''
          exec ${emacs}/bin/emacs "$@"
        '';

      # Emacs unstable refers to the latest tag available. This is often the
      # latest stable build.
      emacs-unstable-nixos = emacsPkgs.emacs-unstable-pgtk |> withNixOSOverride |> withPackages;
      # Emacs git refers to the latest master build, and thus could be flaky.
      emacs-master-nixos = emacsPkgs.emacs-git-pgtk |> withNixOSOverride |> withPackages |> withWrapper;

      ###----------------------------------------
      ##   For macOS
      #------------------------------------------
      # Bare Emacs 31 (Cocoa/NS) for macOS. Base is upstream-stable `emacs31`
      # from nixpkgs -- the 31.x release, NOT master. On top of it we layer
      # the curated emacs-plus patch set: this is the deliberate "in-between"
      # of the now-unmaintained Mac port and a full emacs-plus build -- plain
      # upstream plus only the patches I actually want, all owned here.
      #
      # No Elisp is bundled (Elpaca manages packages at runtime), so this is
      # just the editor binary.
      #
      # Patches are pinned to a homebrew-emacs-plus commit for
      # reproducibility -- bump `emacsPlusPatchRev` to pull newer revisions.
      # If a hash ever mismatches after a bump, replace it with the `got:`
      # value Nix prints.
      emacsPlusPatchRev = "a71a8c148c3b64f68d2b48f9dff64586fc1c97ec";
      emacsPlusPatch =
        path: hash:
        pkgs.fetchpatch {
          url = "https://raw.githubusercontent.com/d12frosted/homebrew-emacs-plus/${emacsPlusPatchRev}/patches/${path}";
          sha256 = hash;
        };
      emacs-31-macos =
        (pkgs.emacs31.override {
          withNativeCompilation = true;
          withNS = true;
          withSQLite3 = true;
          withTreeSitter = true;
          withWebP = true;
          withImageMagick = true;
        }).overrideAttrs
          (oldAttrs: {
            pname = "emacs-plus";
            # NOTE: `--with-xwidgets` (in-Emacs WebKit) was previously enabled
            # here alongside a manual `WebKit` buildInput pulled from
            # `darwin.apple_sdk_11_0.frameworks`. nixpkgs removed that API,
            # which is what broke this build. Modern nixpkgs supplies the SDK
            # automatically, but xwidgets on darwin still needs extra wiring,
            # so it's left off to keep the base build reliable. To re-enable,
            # append `configureFlags = (oldAttrs.configureFlags or []) ++
            # [ "--with-xwidgets" ];` and verify it builds.
            # NOTE: Patches that upstream has absorbed are dropped, not kept:
            # re-applying one fails patchPhase with "Reversed (or previously
            # applied) patch detected" and aborts the build. So far that is
            # emacs-28/no-frame-refocus-cocoa (in 30.2) and
            # emacs-28/fix-window-role -- 31.1's EmacsWindow already reports
            # NSAccessibilityWindowRole, which is what yabai needed, and
            # emacs-plus dropped it from its own 31 formula too.
            #
            # emacs-plus 31 also carries fix-ns-scroll-crash (bug#81585) and
            # fix-ns-x-colors; both apply cleanly to 31.1 if ever wanted.
            patches = (oldAttrs.patches or [ ]) ++ [
              # Rounded, undecorated frame (also needs default-frame-alist tweak)
              (emacsPlusPatch "emacs-31/round-undecorated-frame.patch"
                "KCMEvJzN1OkwFYoMLpZghvdeoO1Ckcxk3Mo19YAf850=")
              # Track OS-level light/dark mode. Applies to 31.1 with offsets
              # and fuzz (the patch is cut against the emacs-31 branch); the
              # hunks were checked to land in EmacsApp as intended.
              (emacsPlusPatch "emacs-31/system-appearance.patch"
                "4+2U+4+2tpuaThNJfZOjy1JPnneGcsoge9r+WpgNDko=")
            ];
          });
    in
    if pkgs.stdenv.isDarwin then
      # Bare Emacs 31 (Cocoa) -- Elisp managed at runtime via Elpaca.
      [ emacs-31-macos ]
    else
      [
        emacs-unstable-nixos
        emacs-master-nixos
      ]
      ++ [
        # For performance update with LSP
        pkgs.emacs-lsp-booster
      ];

  # Symlink .emacs.d to Coding directory
  home.activation.linkEmacsConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    EMACS_CONFIG="${config.home.homeDirectory}/Coding/github.com/rytswd/emacs-config/rytswd"
    if [ -d "$EMACS_CONFIG" ]; then
      $DRY_RUN_CMD rm -rf ${config.home.homeDirectory}/.config/emacs
      $DRY_RUN_CMD ln -sf "$EMACS_CONFIG" ${config.home.homeDirectory}/.config/emacs
    fi
  '';
  # NOTE: The below approach makes use of mkOutOfStoreSymlink utility, which
  # works by ensuring the symlink gets created without copying the files into
  # Nix store. However, this may be problematic during the initial machine
  # setup, where the target files are not available. The above approach makes
  # use of a simple shell script, which is more idiomatic for Home Manager
  # use cases.
  # home.file.".emacs.d".source = config.lib.file.mkOutOfStoreSymlink
  #   "${config.home.homeDirectory}/Coding/github.com/rytswd/emacs-config/rytswd";
}
