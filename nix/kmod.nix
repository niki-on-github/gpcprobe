# gpcprobe.ko, built out-of-tree against the given kernel.
# Use it through the NixOS module (nixosModules.default) so `kernel` is the
# one the host actually boots; a module built for another kernel will not load.
{ lib, stdenv, kernel }:

stdenv.mkDerivation {
  pname = "gpcprobe";
  version = "0-unstable-${kernel.version}";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../gpcprobe.c ../Makefile ];
  };

  nativeBuildInputs = kernel.moduleBuildDependencies;
  hardeningDisable = [ "pic" "format" ];

  # Plain kbuild call (same as the repo Makefile); kernel.moduleMakeFlags
  # carries values with spaces that makeFlags would word-split.
  buildPhase = ''
    runHook preBuild
    make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
      M=$PWD ARCH=${stdenv.hostPlatform.linuxArch} \
      CROSS_COMPILE=${stdenv.cc.targetPrefix} modules
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm444 gpcprobe.ko $out/lib/modules/${kernel.modDirVersion}/extra/gpcprobe.ko
    runHook postInstall
  '';

  meta = {
    description = "Read-only NVIDIA GPU BAR0 register probe (/dev/gpcprobe)";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
  };
}
