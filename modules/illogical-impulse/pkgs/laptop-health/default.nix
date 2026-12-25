{ lib, stdenv }:

stdenv.mkDerivation {
  pname = "laptop-health";
  version = "1.0.0";
  src = ./main.cpp;
  dontUnpack = true;

  buildPhase = ''
    runHook preBuild
    $CXX -std=c++20 -O2 -Wall -Wextra -Werror $src -o laptop-health
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 laptop-health $out/bin/laptop-health
    runHook postInstall
  '';

  meta = {
    description = "Temperature, battery health, and free storage monitor for the Quickshell bar";
    platforms = lib.platforms.linux;
    mainProgram = "laptop-health";
  };
}
