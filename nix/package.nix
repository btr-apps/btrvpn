{ pkgs, inputs }:
let
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
  build = inputs.btrc.lib.buildPackage pkgs;
  src = pkgs.lib.fileset.toSource {
    root = ../src;
    fileset = pkgs.lib.fileset.fileFilter (file: file.hasExt "btrc" || file.name == "btrc.toml" || file.name == "btrc.lock") ../src;
  };
in rec {
  # Unwrapped privileged helper managing only the isolated nftables table `inet btrvpn_killswitch`
  # (Linux) or pf anchor `com.btrapps.btrvpn.killswitch` (macOS).
  # Built without a shell wrapper so NixOS `security.wrappers` can grant `cap_net_admin+ep` directly.
  killswitch = build {
    name = "btrvpn-killswitch";
    inherit src;
    programs = {
      btrvpn-killswitch = "KillSwitchMain.btrc";
    };
    linkPlan = true;
  };

  # The desktop window, CLI, and tray status item. On Linux, wrappers pin exact Nix store paths for
  # sibling `btrvpn`, `nmcli`, `nft`, Vulkan, and the NixOS `btrvpn-killswitch` security wrapper.
  btrvpn = build {
    name = "btrvpn";
    inherit src;
    programs = {
      btrvpn = "Main.btrc";
      btrvpn-tray = "TrayMain.btrc";
    };
    linkPlan = true;
    buildInputs = pkgs.lib.optionals isLinux [ pkgs.gtk4 pkgs.wayland pkgs.libx11 ];
    postInstall = ''
      mkdir -p "$out/share/btrvpn/resources/fixtures"
      cp "${../goals.toml}" "$out/share/btrvpn/goals.toml"
      cp -r "${../resources/fixtures/goals}" "$out/share/btrvpn/resources/fixtures/goals"
    '' + (if isLinux then ''
      wrapProgram "$out/bin/btrvpn" \
        --prefix LD_LIBRARY_PATH : "${pkgs.vulkan-loader}/lib" \
        --prefix PATH : "${pkgs.lib.makeBinPath [ pkgs.networkmanager pkgs.nftables ]}" \
        --set BTRVPN_NMCLI_BIN "${pkgs.networkmanager}/bin/nmcli" \
        --set BTRVPN_KILLSWITCH_BIN "/run/wrappers/bin/btrvpn-killswitch" \
        --set BTRVPN_SHARE_DIR "$out/share/btrvpn"
      wrapProgram "$out/bin/btrvpn-tray" \
        --prefix LD_LIBRARY_PATH : "${pkgs.vulkan-loader}/lib" \
        --prefix PATH : "${pkgs.lib.makeBinPath [ pkgs.networkmanager pkgs.nftables ]}" \
        --set BTRVPN_BIN "$out/bin/btrvpn" \
        --set BTRVPN_NMCLI_BIN "${pkgs.networkmanager}/bin/nmcli" \
        --set BTRVPN_KILLSWITCH_BIN "/run/wrappers/bin/btrvpn-killswitch"
    '' else ''
      wrapProgram "$out/bin/btrvpn" \
        --set BTRVPN_SHARE_DIR "$out/share/btrvpn"
      wrapProgram "$out/bin/btrvpn-tray" \
        --set BTRVPN_BIN "$out/bin/btrvpn"
    '');
  };

  # The icon as Steam and other launchers that take no SVG want it.
  icon = pkgs.runCommand "btrvpn-icon.png" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    rsvg-convert --width 256 --height 256 ${../resources/icon.svg} --output $out
  '';

  # Named after the program, so the desktop gives the window this name and icon.
  entry = pkgs.makeDesktopItem {
    name = "btrvpn";
    desktopName = "BTRVPN";
    comment = "Connect to a WireGuard VPN";
    exec = "${btrvpn}/bin/btrvpn";
    icon = "${../resources/icon.svg}";
    categories = [ "Network" ];
  };
}
