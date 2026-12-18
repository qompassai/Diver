# hyprland-session: the programs this skill names, pinned. The comment after each package is the line that names it.
#
# Named by the skill but not supplied here:
#   hyprctl: talks to the running compositor (SKILL.md:39)
{
  description = "hyprland-session: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          pkgs.coreutils # SKILL.md:48, SKILL.md:72, SKILL.md:55
          pkgs.procps # SKILL.md:70
          pkgs.quickshell # SKILL.md:73, SKILL.md:76, SKILL.md:130
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "hyprland-session-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in ln pkill qs quickshell sleep; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
