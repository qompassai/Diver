# mature-avatar-pipeline: the programs this skill names, pinned. The comment after each package is the line that names it.
#
# Named by the skill but not supplied here:
#   aseprite: unfree licence, refused by nixpkgs defaults (SKILL.md:54)
{
  description = "mature-avatar-pipeline: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          # nixpkgs calls this luac; the skill calls it luac5.3: SKILL.md:41
          (pkgs.writeShellScriptBin "luac5.3" ''exec ${pkgs.lua5_3}/bin/luac "$@"'')
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "mature-avatar-pipeline-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in luac5.3; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
