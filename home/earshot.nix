{ lib, fetchFromGitHub, ffmpeg, python3Packages }:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "earshot";
  version = "1.0.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "Leonxlnx";
    repo = "earshot";
    tag = "v${finalAttrs.version}";
    hash = "sha256-wMAmFjs/M3fc0VT+wMSQDJbJS06NbBWExiJeD5Nyuzc=";
  };

  build-system = [ python3Packages.setuptools ];

  dependencies = with python3Packages; [
    numba
    numpy
    scipy
    soundfile
    soxr
  ];

  makeWrapperArgs = [ "--prefix" "PATH" ":" (lib.makeBinPath [ ffmpeg ]) ];

  meta = {
    description = "Generate sound effects from text prompts";
    homepage = "https://github.com/Leonxlnx/earshot";
    license = lib.licenses.mit;
    mainProgram = "earshot";
  };
})
