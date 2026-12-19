# Userspace frontends (gpc_probe.py, blackbox.py). Stdlib-only Python;
# nvidia-smi is looked up on PATH at runtime (it ships with the driver).
{ lib, stdenvNoCC, python3 }:

stdenvNoCC.mkDerivation {
  pname = "gpcprobe-tools";
  version = "0-unstable";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../gpc_probe.py ../blackbox.py ];
  };

  buildInputs = [ python3 ];
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 gpc_probe.py $out/bin/gpc-probe
    install -Dm755 blackbox.py  $out/bin/gpcprobe-blackbox
    runHook postInstall
  '';

  # rewrites "#!/usr/bin/env python3" to the store python
  postFixup = "patchShebangs $out/bin";

  meta = {
    description = "GA100 floorsweep fuse probe and inforom black-box decoder (needs gpcprobe.ko loaded)";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
    mainProgram = "gpc-probe";
  };
}
