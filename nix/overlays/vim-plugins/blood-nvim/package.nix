{
  vimUtils,
  fetchFromGitHub,
}:

vimUtils.buildVimPlugin rec {
  pname = "blood-nvim";
  version = "0.0.28";

  src = fetchFromGitHub {
    owner = "anomalyco";
    repo = "blood";
    tag = "v${version}";
    sparseCheckout = [ "editors/nvim" ];
    hash = "sha256-CbWmylMNdQ+GFmjPi9e5JO2yxWV+Az/yPabNBqqdPPc=";
  };

  sourceRoot = "${src.name}/editors/nvim";

  meta.homepage = "https://github.com/anomalyco/blood/tree/dev/editors/nvim";
}
