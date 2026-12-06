{
  description = "museum: Central, append-only backup of agent sessions from every machine.";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      packageJson = builtins.fromJSON (builtins.readFile ./package.json);

      museum-package =
        {
          lib,
          stdenvNoCC,
          python3,
        }:
        stdenvNoCC.mkDerivation {
          pname = "museum";
          version = packageJson.version;

          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./bin/museum
              ./bin/museum-sync
              ./skills
              ./package.json
              ./README.md
              ./LICENSE
            ];
          };

          buildInputs = [ python3 ];

          installPhase = ''
            runHook preInstall
            mkdir -p $out/bin $out/skills
            install -m 755 bin/museum bin/museum-sync $out/bin/
            cp -r skills/museum $out/skills/
            install -m 644 package.json README.md LICENSE $out/
            runHook postInstall
          '';

          # Full unittest suite runs via `nix develop` in CI (several tests
          # invoke host paths like /bin/bash); smoke-test the installed CLI here.
          doInstallCheck = true;
          installCheckPhase = ''
            runHook preInstallCheck
            $out/bin/museum version >/dev/null
            runHook postInstallCheck
          '';

          meta = {
            description = "Central, append-only backup of agent sessions from every machine, searchable by agents";
            homepage = "https://github.com/mu-crew/museum";
            license = lib.licenses.mit;
            mainProgram = "museum";
            platforms = lib.platforms.unix;
          };
        };

      inherit (nixpkgs) lib;
      systems = lib.systems.flakeExposed;
      forAllSystems = lib.genAttrs systems;
      nixpkgsFor = forAllSystems (system: nixpkgs.legacyPackages.${system});
    in
    {
      checks = forAllSystems (system: {
        inherit (self.packages.${system}) museum;
      });

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgsFor.${system};
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.python3
              pkgs.ruff
              pkgs.ty
              pkgs.shellcheck
              pkgs.shfmt
              pkgs.git
              pkgs.rsync
            ];
          };
        }
      );

      formatter = forAllSystems (system: nixpkgsFor.${system}.nixfmt);

      packages = forAllSystems (
        system:
        let
          museum = nixpkgsFor.${system}.callPackage museum-package { };
        in
        {
          inherit museum;
          default = museum;
        }
      );

      overlays.default = final: _: {
        museum = final.callPackage museum-package { };
      };
    };
}
