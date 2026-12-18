# arch-system-update: the programs this skill names, pinned. The comment after each package is the line that names it.
#
# Named by the skill but not supplied here:
#   pacman: the Arch package manager acts on this host (SKILL.md:53)
#   paru: the Arch package manager acts on this host (SKILL.md:71)
#   snapper: acts on this host (SKILL.md:41)
{
  description = "arch-system-update: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          pkgs.bun # SKILL.md:93
          pkgs.coreutils # SKILL.md:146, SKILL.md:155
          pkgs.dotnet-sdk_10 # SKILL.md:94
          pkgs.gawk # SKILL.md:99, SKILL.md:146
          pkgs.uv # SKILL.md:99, SKILL.md:102, SKILL.md:107
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "arch-system-update-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in awk bun dotnet head uv; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
