# local-mcp-builder: the programs this skill names, pinned. The comment after each package is the line that names it.
{
  description = "local-mcp-builder: the environment this skill runs in";

  # One nixpkgs revision for every estate skill.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      shell = pkgs.mkShellNoCC {
        packages = [
          pkgs.cargo # SKILL.md:193, SKILL.md:6
          pkgs.curl # references/protocol-versions.md:36, references/protocol-versions.md:38
          pkgs.gcc # SKILL.md:193, SKILL.md:6
          pkgs.jq # references/protocol-versions.md:36, references/protocol-versions.md:38
          pkgs.neovim # SKILL.md:6
          pkgs.nodejs # SKILL.md:6
          pkgs.python3 # scripts/handshake.py:1, SKILL.md:6
          pkgs.rustc # SKILL.md:193, SKILL.md:6
          pkgs.typescript # SKILL.md:193
          pkgs.uv # SKILL.md:150, SKILL.md:6
        ];
      };
    in
    {
      devShells.${system}.default = shell;

      # Fails unless every program above resolves.
      checks.${system}.default =
        pkgs.runCommandLocal "local-mcp-builder-tools" { inherit (shell) nativeBuildInputs; }
          ''
            for tool in cargo cc curl jq node npm nvim python3 rustc tsc uv; do command -v "$tool" || exit 1; done
            touch "$out"
          '';
    };
}
