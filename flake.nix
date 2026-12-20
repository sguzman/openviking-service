{
  description = "OpenViking service launcher for an explicitly supplied runtime";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/release-26.11";

  outputs = {self, nixpkgs}: {
    # The upstream Python runtime is supplied by the consumer. No credentials,
    # model files, configuration or memory data are included in this flake.
    lib.mkLauncher = {pkgs, openviking}:
      pkgs.callPackage ./nix/launcher.nix {inherit openviking;};

    packages.x86_64-linux.openviking-runtime = import ./nix/runtime.nix {
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    };

    checks.x86_64-linux.runtime = let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      runtime = self.packages.x86_64-linux.openviking-runtime;
    in pkgs.runCommand "openviking-runtime-smoke" {} ''
      test -x ${runtime}/bin/openviking-server
      HOME=$TMPDIR ${runtime}/bin/python -c "import openviking; from llama_cpp import Llama"
      touch "$out"
    '';

    checks.x86_64-linux.launcher = let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      fake = pkgs.writeShellScriptBin "openviking-server" ''
        printf '%s\n' "$@"
      '';
      launcher = self.lib.mkLauncher {inherit pkgs; openviking = fake;};
    in
      pkgs.runCommand "openviking-launcher-check" {} ''
        export HOME=/tmp/openviking-test-home
        ${launcher}/bin/openviking-service-launcher > actual
        printf '%s\n' --config "$HOME/.openviking/ov.conf" --host 127.0.0.1 --port 1933 > expected
        ${pkgs.diffutils}/bin/diff -u expected actual
        ${launcher}/bin/openviking-service-launcher doctor > actual
        printf '%s\n' doctor > expected
        ${pkgs.diffutils}/bin/diff -u expected actual
        touch "$out"
      '';
  };
}
