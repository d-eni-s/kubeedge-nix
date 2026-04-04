final: prev:
let
  inherit (prev) callPackage;
in
{

  kubeedge = callPackage ./kubeedge { };

  kubeedge-crds = callPackage ./kubeedge-crds { };

}
