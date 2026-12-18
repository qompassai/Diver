# local-frontend-design: the programs this skill names, pinned. The comment after each package is the line that names it.
{
  description = "local-frontend-design: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          pkgs.bash # scripts/check-self-contained.sh:1
          pkgs.coreutils # scripts/check-self-contained.sh:47, scripts/check-self-contained.sh:51
          pkgs.gnugrep # scripts/check-self-contained.sh:26, scripts/check-self-contained.sh:27
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "local-frontend-design-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in bash grep head wc; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
