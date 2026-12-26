# gpcprobe.ko, built out-of-tree against the given kernel.
# Use it through the NixOS module (nixosModules.default) so `kernel` is the
# one the host actually boots; a module built for another kernel will not load.
{ lib, stdenv, kernel, kernelModuleMakeFlags }:

let
  # kernelModuleMakeFlags: needed since NixOS 26.11, they sign the module and write the gpcprobe.ko.cer that the
  # kernel module tree expects. Escaped here because makeFlags would word-split values with spaces.
  make = target: ''
    make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
      ${lib.escapeShellArgs kernelModuleMakeFlags} \
      M=$PWD ARCH=${stdenv.hostPlatform.linuxArch} \
      CROSS_COMPILE=${stdenv.cc.targetPrefix} \
      INSTALL_MOD_PATH=$out INSTALL_MOD_DIR=extra ${target}
  '';
in
stdenv.mkDerivation {
  pname = "gpcprobe";
  version = "0-unstable-${kernel.version}";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../gpcprobe.c ../Makefile ];
  };

  nativeBuildInputs = kernel.moduleBuildDependencies;
  hardeningDisable = [ "pic" "format" ];

  buildPhase = ''
    runHook preBuild
    ${make "modules"}
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    ${make "modules_install"}
    runHook postInstall
  '';

  meta = {
    description = "Read-only NVIDIA GPU BAR0 register probe (/dev/gpcprobe)";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
  };
}
