{pkgs, ...}: let
  basalt = pkgs.callPackage ../../pkgs/basalt.nix {};
  model = "/home/rob/.cache/huggingface/hub/models--jesdga--Qwen4-35B-A3B-Basalt/snapshots/4fb875b2d5464e9e0db9071a43d78f9786720b03/Qwen4-35B-A3B-NVFP4.basalt";
in {
  systemd.services.basalt = {
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      User = "rob";
      ExecStart = builtins.concatStringsSep " " [
        "${basalt}/bin/basalt serve ${model}"
        "--port 18431"
        "--kv int8"
        "--max-context 524288"
        "--ple-io ram"
        "--vision dynamic"
        "--idle-unload 120"
        "--lazy"
      ];
      TimeoutStopSec = 60;
      Restart = "on-failure";
    };
  };
}
