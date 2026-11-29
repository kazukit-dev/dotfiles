## Quick Reference

See @README.md for project overview, architecture, and available commands.

## Convention

- Commit straight to `main` and push with `git push origin main`. The admin bypass on the pull-request and status-check rulesets allows it. Open a pull request only when asked or when the change needs review. Never force push.

- Pin action versions to commit SHAs using `pinact`:
  ```sh
  nix run nixpkgs#pinact
  ```

- Install AI agent packages through the `llm-agents` flake input, which keeps them up to date with the latest releases. Consume its `packages` output directly (not an overlay) so binaries come from cache.numtide.com.
  ```nix
  packages = with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
    <package>
  ];
  ```