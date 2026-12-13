# BTRVPN

A native switch for one WireGuard tunnel, with a desktop window, a tray icon, a CLI, and an OS firewall kill switch. Written in [btrc](https://github.com/btr-apps/btrc).

Source: https://github.com/btr-apps/btrvpn

## Use it

```sh
btrvpn                              # open the window
btrvpn choose [FILE]                # remember a WireGuard .conf (or pick one)
btrvpn connect | disconnect | toggle
btrvpn status                       # connected, connecting or disconnected
btrvpn killswitch [status|on|off]
```

`~/.config/btrvpn/config.json` keeps the chosen `.conf` path, recent profiles, and the kill switch setting. The `.conf` itself stays where you keep it. On Linux the tunnel goes up through NetworkManager (temporary profile `vpn`) with a `wg-quick` fallback; on macOS through `scutil` or `wg-quick`.

The kill switch is the nftables table `inet btrvpn_killswitch` on Linux, applied by the `btrvpn-killswitch` helper, and the pf anchor `com.btrapps.btrvpn.killswitch` on macOS. The UI reports it on only after the live firewall rules have been read back.

## NixOS

```nix
{
  inputs.btrvpn.url = "github:btr-apps/btrvpn";
  imports = [ inputs.btrvpn.nixosModules.default ];
  programs.btrvpn.enable = true;   # needs NetworkManager
}
```

The module installs `btrvpn`, `btrvpn-tray`, the launcher, and the `/run/wrappers/bin/btrvpn-killswitch` wrapper (`cap_net_admin+ep`, for members of `networkmanager`). It defaults `networking.firewall.checkReversePath` to `"loose"` and exposes `programs.btrvpn.icon` (PNG) for Steam shortcuts.

## Build and test

```sh
btrc-build build       # compile btrvpn, btrvpn-tray, btrvpn-killswitch
btrc-build check       # pure-BTRC, class-LOC, and format checks
nix build .#btrvpn
btrc-build task unit   # unit-btrvpn: settings, key-file hygiene, nftables and pf rules
btrc-build task vm     # vm-tunnel: two-machine WireGuard test (needs KVM, Linux only)
btrc-build task lint   # nix flake check --no-build
```

The flake packages `x86_64-linux`, `aarch64-linux`, and `aarch64-darwin`.
