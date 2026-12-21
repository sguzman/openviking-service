# Build-only candidate for the upstream CPU local-embedding runtime.
# The upstream lock is preserved verbatim. Replace its editable root with the
# published wheel, keeping the locked dependency graph and extras.
{ pkgs }:
let
  inherit (pkgs) lib;
  buildSystems = builtins.getFlake "github:pyproject-nix/build-system-pkgs/bdbc5f8dd2ad6136bb2ccecb14f6ec343965b194";
  uv2nix = buildSystems.inputs.uv2nix;
  pyproject = buildSystems.inputs.pyproject-nix;
  upstreamLock = builtins.fromTOML (builtins.readFile ../upstream/uv.lock);
  lock = upstreamLock // {
    package = map (p: if p.name != "openviking" then p else p // {
      version = "0.5.0";
      source = { registry = "https://pypi.org/simple"; };
      wheels = [{
        url = "https://files.pythonhosted.org/packages/89/ba/e1449bed9a843d1b0b5544a6479acd7c9fdf3f25a071749c1d9a7c1244c1/openviking-0.5.0-cp310-abi3-manylinux_2_31_x86_64.whl";
        hash = "sha256:2831f66c9c1aa3095f24d135c81d08ec943ad245caf93504722d7aa2d9e27f19";
      }];
    }) upstreamLock.package;
  };
  workspace = uv2nix.lib.workspace.loadWorkspace {
    workspaceRoot = ../.;
    uvLock = lock;
    pyproject = {};
  };
  spec = { openviking = [ "local-embed" ]; };
  overlay = workspace.mkPyprojectOverlay {
    sourcePreference = "wheel";
    dependencies = spec;
  };
  python = pkgs.python313;
  pythonSet = (pkgs.callPackage pyproject.build.packages { inherit python; }).overrideScope
    (lib.composeManyExtensions [
      buildSystems.overlays.wheel
      overlay
      (final: prev: {
        # This legacy sdist has no build-system declaration.
        sgmllib3k = prev.sgmllib3k.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or []) ++ final.resolveBuildSystem {
            setuptools = [];
          };
        });
        llama-cpp-python = prev.llama-cpp-python.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or []) ++ final.resolveBuildSystem {
            scikit-build-core = [];
          } ++ [ pkgs.cmake pkgs.ninja pkgs.pkg-config ];
          CMAKE_ARGS = "-DGGML_NATIVE=OFF -DGGML_CUDA=OFF";
        });
      })
    ]);
in
assert pkgs.stdenv.hostPlatform.system == "x86_64-linux";
pythonSet.mkVirtualEnv "openviking-0.5.0-cpu" spec
