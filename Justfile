# Run tests & checks
test:
  alejandra --check .
  nix flake check
