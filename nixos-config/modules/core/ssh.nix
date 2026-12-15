{
  services.openssh = {
    # Enable the OpenSSH daemon.
    enable = true;
    ports = [8422];

    # Key-only. sshd is the front door for everything remote, Rex included
    # (it connects with `ssh://`; see user-config/modules/terminal/rex.nix),
    # and the port is open on every interface, so a password here is
    # reachable from whatever network a laptop joins. Keys per user live
    # next to the account, e.g. user-config/ryota/remote-access.nix.
    #
    # KbdInteractiveAuthentication must go too: with PAM it is just password
    # login under another name. Cloud hosts (aws-ec2-metal, hetzner-cloud)
    # still force their own port and settings on top.
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };
}
