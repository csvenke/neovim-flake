{
  description = "nib integration fixture";

  outputs =
    { self }:
    {
      lib = import ./default.nix;
    };
}
