# rosenpass-pqc-vpn: the programs this skill names, pinned. The comment after each package is the line that names it.
{
  description = "rosenpass-pqc-vpn: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          pkgs.bash # SKILL.md:63, SKILL.md:121
          pkgs.coreutils # SKILL.md:107
          pkgs.gnugrep # SKILL.md:60, SKILL.md:61
          pkgs.rosenpass # SKILL.md:9, SKILL.md:12, SKILL.md:62
          pkgs.wireguard-tools # SKILL.md:11, SKILL.md:23, SKILL.md:62
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "rosenpass-pqc-vpn-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in bash chmod grep rosenpass wg wg-quick; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
