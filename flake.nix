{
  description = "gpcprobe — read-only GA100 floorsweep fuse probe (kernel module + Python frontends)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        gpcprobe-tools = pkgs.callPackage ./nix/tools.nix { };
        # Built against nixpkgs' default kernel — only useful if that is the
        # kernel you run. On NixOS use nixosModules.default instead.
        gpcprobe-kmod = pkgs.linuxPackages.callPackage ./nix/kmod.nix { };
        default = gpcprobe-tools;
      });

      apps = forAllSystems (pkgs:
        let tools = self.packages.${pkgs.stdenv.hostPlatform.system}.gpcprobe-tools; in rec {
          gpc-probe = {
            type = "app";
            program = "${tools}/bin/gpc-probe";
            meta.description = "GA100 floorsweep fuse probe";
          };
          blackbox = {
            type = "app";
            program = "${tools}/bin/gpcprobe-blackbox";
            meta.description = "inforom black-box dump (BBX / DEM / OMS)";
          };
          default = gpc-probe;
        });

      nixosModules.default = { config, lib, pkgs, ... }:
        let cfg = config.programs.gpcprobe; in
        {
          options.programs.gpcprobe = {
            enable = lib.mkEnableOption "gpcprobe kernel module and frontends";
            autoLoad = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = ''
                Load gpcprobe.ko at boot. When false the module is only
                installed; load it on demand with `modprobe gpcprobe`.
              '';
            };
          };

          config = lib.mkIf cfg.enable {
            boot.extraModulePackages = [
              (config.boot.kernelPackages.callPackage ./nix/kmod.nix { })
            ];
            boot.kernelModules = lib.mkIf cfg.autoLoad [ "gpcprobe" ];
            environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.gpcprobe-tools ];
          };
        };

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
