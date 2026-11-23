{
  lib,
  fetchFromGitHub,
  cmake,
  ninja,
  autoAddDriverRunpath,
  cudaPackages_13,
  ffmpeg-headless,
  python3,
  basaltModels ? ["qwen4exp"],
  cudaArch ? "120",
}: let
  cudaPackages = cudaPackages_13;

  python = python3.withPackages (ps:
    with ps; [
      numpy
      jinja2
      markupsafe
      regex
      pyyaml
      tqdm
      pillow
      pypdf
      psutil
    ]);
in
  cudaPackages.backendStdenv.mkDerivation (finalAttrs: {
    pname = "basalt";
    version = "0.7.3";

    src = fetchFromGitHub {
      owner = "jesdga95";
      repo = "basalt";
      tag = "v${finalAttrs.version}";
      hash = "sha256-EIzUCvE1L82L/+sjP4S5af1yfwetSD00Syob8agzgUM=";
    };

    nativeBuildInputs = [
      cmake
      ninja
      cudaPackages.cuda_nvcc
      autoAddDriverRunpath
    ];

    buildInputs = [
      cudaPackages.cuda_cudart
      cudaPackages.cccl
      cudaPackages.nvtx
      cudaPackages.libcublas
    ];

    cmakeFlags = [
      (lib.cmakeFeature "BASALT_MODELS" (lib.concatStringsSep ";" basaltModels))
      (lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES" cudaArch)
      (lib.cmakeFeature "CMAKE_CUDA_RUNTIME_LIBRARY" "Shared")
      (lib.cmakeBool "BUILD_TESTING" false)
    ];

    installPhase = ''
      runHook preInstall
      root=$out/share/basalt
      mkdir -p $root $out/bin
      cp -r ../bin ../serve ../tools ../data ../requirements.txt ../LICENSE ../THIRD_PARTY_LICENSES $root/
      ln -s ${python} $root/.venv
      for b in $root/bin/*; do
        ln -s $b $out/bin/$(basename $b)
      done
      runHook postInstall
    '';

    postFixup = ''
      for b in $out/share/basalt/bin/*; do
        patchelf --add-rpath ${lib.getLib ffmpeg-headless}/lib $b
      done
    '';

    passthru = {inherit python;};

    meta = {
      description = "Inference engine for MoE models on NVIDIA Blackwell GPUs";
      homepage = "https://github.com/jesdga95/basalt";
      license = lib.licenses.mit;
      platforms = ["x86_64-linux"];
      mainProgram = "basalt";
    };
  })
