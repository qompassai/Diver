# love2d-scaffold: the programs this skill names, pinned. The comment after each package is the line that names it.
{
  description = "love2d-scaffold: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          pkgs.love # SKILL.md:58, SKILL.md:66
          pkgs.lua5_4 # SKILL.md:47, scripts/new-game.lua:1
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "love2d-scaffold-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in love lua; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
