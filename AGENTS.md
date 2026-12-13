# BTRVPN

A switch for one WireGuard tunnel (window, tray, CLI, firewall kill switch), in btrc. `src/Main.btrc` is `btrvpn`, `src/TrayMain.btrc` is `btrvpn-tray`, `src/KillSwitchMain.btrc` is the privileged `btrvpn-killswitch` helper. `nix/` holds the package and the `programs.btrvpn` NixOS module; `resources/` the icon.

- Build: `btrc-build build` or `nix build .#btrvpn`. Check: `btrc-build check`. Test: `btrc-build task unit`, `btrc-build task vm` (needs KVM), `btrc-build task lint`.
- The kill switch only ever touches its own nftables table `inet btrvpn_killswitch` or pf anchor `com.btrapps.btrvpn.killswitch`. Never widen the helper beyond that.
- The UI must not show the kill switch as on unless the live firewall rules were read back and verified.
- WireGuard keys are staged only in `0700` runtime directories as `0600` files and zeroed before unlinking. Never stage them in `/tmp` or `/etc`.
