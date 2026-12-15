# Rex -- Superlogical's multiplexer, as the prebuilt release from the `rex`
# flake input (snapshot channel).
#
# Not imported by the terminal bundle's default.nix: the admin profile pulls
# in the bundle too, and this should stay with my own account. Import this
# leaf directly from a profile (ryota's nixos.nix and macos.nix do).
#
# The flake's home-manager module does the wiring:
#
#   - `programs.rex` installs rex, writes the xterm-rex terminfo entry to
#     ~/.terminfo, and puts the ssh guard (TERM falls back to xterm-256color
#     on hosts without xterm-rex) at the top of ~/.ssh/config. The guard
#     needs `programs.ssh.enable`, which vcs/git/yubikey.nix sets.
#   - `services.rex` keeps a personal server running as a systemd user
#     service, on the $XDG_RUNTIME_DIR/rex socket every rex command uses.
#     Linux only -- on macOS the Rex app runs the server, and the module
#     refuses `services.rex` there.
#
# Docs: https://www.superlogical.com/rex/docs/linux/installation
{ pkgs, inputs, ... }:
{
  imports = [ inputs.rex.homeManagerModules.default ];

  programs.rex.enable = true;

  # NOTE: The user service stops at logout, which ends every session, and the
  # module warns about that on every switch. Fine on desktops where I'm
  # logged in anyway; `users.users.ryota.linger` would keep it running. A
  # switch never restarts a running server (X-SwitchMethod = keep-old), so a
  # new build only takes over after `systemctl --user restart rex`.
  #
  # Saved sessions, `rex hosts`, and the host ID live in ~/.local/state/rex,
  # persisted on impermanence hosts (see ryota/persist-impermanence.nix).
  #
  # The server only listens on local Unix sockets. For remote use, forward
  # the socket over ssh rather than opening a network listener: the server
  # sees the forwarded connection as this account (uid over unix), so ssh
  # stays the only thing doing authentication.
  #
  #     ssh -N -L /tmp/rex-<host>.sock:/run/user/<uid>/rex/server.sock <host>
  #     rex -S unix:///tmp/rex-<host>.sock ls
  services.rex.enable = pkgs.stdenv.hostPlatform.isLinux;
}
