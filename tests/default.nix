{ pkgs, inputs }:
let
  tests = (inputs.btrc.lib.buildPackage pkgs) {
    name = "btrvpn-tests";
    src = (import ./lib/test-source.nix { inherit pkgs inputs; }) {
      root = ./..;
      fileset = pkgs.lib.fileset.unions [
        ./UnitTests.btrc ./VpnQA.btrc ./btrc.toml ../goals.toml ../resources/fixtures/goals (pkgs.lib.fileset.fileFilter (file: file.hasExt "btrc" || file.name == "btrc.toml" || file.name == "btrc.lock") ../src)
      ];
    };
    programs = {
      btrvpn-unit-tests = "tests/UnitTests.btrc";
      btrvpn-qa = "tests/VpnQA.btrc";
    };
    linkPlan = true;
  };
  goalsBundle = pkgs.lib.fileset.toSource {
    root = ./..;
    fileset = pkgs.lib.fileset.unions [ ../goals.toml ../resources/fixtures/goals ];
  };
in pkgs.runCommand "btrvpn-check" { } ''
  export BTRC_GOALS_MANIFEST="${goalsBundle}/goals.toml"
  export BTRVPN_SHARE_DIR="${goalsBundle}"
  ${tests}/bin/btrvpn-unit-tests
  touch $out
''
