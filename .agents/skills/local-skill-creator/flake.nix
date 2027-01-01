# local-skill-creator: the programs this skill names, pinned. The comment after each package is the line that names it.
#
# Named by the skill but not supplied here:
#   skill-validator: not packaged in the pinned nixpkgs; optional (SKILL.md:42)
#   skills-ref: not packaged in the pinned nixpkgs; optional (SKILL.md:30)
#
# Variables the skill reads or sets:
#   SKILLS_REF (scripts/validate.sh:37)
#   SKILL_VALIDATOR (scripts/validate.sh:44)
{
  description = "local-skill-creator: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          pkgs.bash # SKILL.md:58, scripts/validate.sh:1
          pkgs.coreutils # scripts/validate.sh:54, scripts/validate.sh:55, scripts/validate.sh:83
          pkgs.findutils # scripts/validate.sh:95, scripts/validate.sh:97
          pkgs.gawk # scripts/validate.sh:53
          pkgs.git # SKILL.md:48, SKILL.md:59, scripts/validate.sh:103
          pkgs.gnugrep # scripts/validate.sh:54, scripts/validate.sh:83
          pkgs.gnused # scripts/validate.sh:54, scripts/validate.sh:83
          pkgs.lua5_4 # SKILL.md:58
          pkgs.python3 # SKILL.md:58, scripts/validate.sh:63
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "local-skill-creator-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in awk basename bash find git grep head luac python3 sed sort; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
