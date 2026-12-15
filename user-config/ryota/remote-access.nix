# Remote access to ryota's account on the personal workstations (z13, g14,
# the Mac VMs). Kept out of ./create.nix on purpose: that file is shared with
# the devbox and the Macs, which manage remote access on their own.
#
# - Keys: the personal set the devbox already trusts -- the YubiKey GPG auth
#   key, the YubiKey FIDO2 auth keys, and the Mac's Secure Enclave key
#   (Secretive). The provisioner key is left out: it exists for deploying
#   to remote hosts, which these machines aren't.
# - Linger: keeps ryota's user manager running with nobody logged in, so the
#   Rex server -- and every session in it -- survives logging out of the
#   desktop, and an `ssh://` connection finds it still there. Side effect:
#   every user service WantedBy default.target starts at boot and keeps
#   running after logout (rex, ollama, sops-nix, pueued, ...).
{ lib, ... }:
let
  allKeys = import ../../shared/keys.nix;
in
{
  users.users.ryota = {
    openssh.authorizedKeys.keys = [
      allKeys.gpg-ssh
      allKeys.secretive
    ]
    ++ lib.mapAttrsToList (_: key: key.auth) allKeys.yubikey;
    linger = true;
  };
}
