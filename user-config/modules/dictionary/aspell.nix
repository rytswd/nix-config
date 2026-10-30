{ pkgs, ... }:
{
  home.packages = [
    # http://aspell.net/
    # NOTE: GNU Aspell setup takes a function argument.
    (pkgs.aspellWithDicts (dicts: with dicts; [
      pkgs.aspellDicts.en
      # NOTE: `en-computers` and `en-science` were removed from nixpkgs
      # (2026-09-28) -- the former's upstream URL now points to a gambling
      # website, the latter's upstream is gone -- so there is nothing left
      # to package them from.
    ]))
  ];
}
