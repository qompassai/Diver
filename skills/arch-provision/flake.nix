# arch-provision: the programs this skill names, pinned. The comment after each package is the line that names it.
#
# Named by the skill but not supplied here:
#   makepkg: the Arch package manager acts on this host (SKILL.md:78)
#   nvidia-smi: comes with the host GPU driver (SKILL.md:45)
#   pacman: the Arch package manager acts on this host (SKILL.md:53)
#   snapper: acts on this host (SKILL.md:84)
#   yay: the Arch package manager acts on this host (SKILL.md:115)
{
  description = "arch-provision: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          pkgs.bun # SKILL.md:126, SKILL.md:129
          pkgs.gnugrep # SKILL.md:45, SKILL.md:65
          pkgs.gnused # SKILL.md:66
          pkgs.pciutils # SKILL.md:45
          pkgs.util-linux # SKILL.md:42, SKILL.md:87
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "arch-provision-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in bun findmnt grep lspci sed; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
