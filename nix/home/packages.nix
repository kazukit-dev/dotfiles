# CLI tools and development environment packages
# Installed via Nixpkgs (cross-platform CLI tools)
# For GUI apps and macOS-specific tools, see nix/darwin/homebrew.nix
{
  pkgs,
  inputs,
  ...
}:
let
  czg = pkgs.writeShellScriptBin "czg" ''
    exec ${pkgs.bun}/bin/bunx czg@1.12.0 "$@"
  '';
  difit = pkgs.writeShellScriptBin "difit" ''
    exec ${pkgs.bun}/bin/bunx difit@4.0.3 "$@"
  '';
  leaf = pkgs.writeShellScriptBin "leaf" ''
    exec ${pkgs.bun}/bin/bunx @rivolink/leaf@1.29.3 "$@"
  '';
  quint-language-server = pkgs.callPackage ../pkgs/quint-language-server.nix { };
  tree-sitter-quint = pkgs.tree-sitter-grammars.tree-sitter-quint;
in
{
  home = {
    packages =
      (with pkgs; [
        # Cloud & Infrastructure
        awscli2 # AWS command line interface

        # CLI Tools
        bat # cat with syntax highlighting (used by zeno previews)
        curl # HTTP client
        eza # Modern replacement for ls with colors and git integration
        jq # Command-line JSON processor
        lazygit # Terminal UI for git commands
        zoxide # Smarter cd command that learns your habits
        tree # Directory tree visualization
        fzf # Fuzzy finder for command-line
        git # version control
        gomi # Trash CLI for safely deleting files
        gh # GitHub CLI
        ghq # GitHub repository management CLI
        neovim # Vim-based text editor
        ast-grep # code search CLI
        ctx7 # context7 CLI
        mcp-nixos # NixOS MCP server (used by .mcp.json and .codex/config.toml)

        # Development
        python314
        uv # Python package manager
        nodejs_24
        pnpm_11 # JavaScript package manager
        bun # JavaScript runtime and toolkit
        deno # JavaScript runtime
        rustc # Rust compiler
        cargo # Rust package manager
        rustfmt # Rust code formatter
        clippy # Rust linter

        # Formal Methods
        quint # Quint specification language CLI

        # Shell
        zsh # Z shell
        starship # Cross-shell prompt
        sheldon # Shell plugin manager

        # Containerization
        colima # Container runtime
        docker
        docker-compose

        # AI Tools
        ollama

        # Git Tools
        czg
        difit
        leaf
      ])
      ++ (with pkgs; [
        # Neovim Dependencies
        ripgrep # search tool
        tree-sitter # Parser generator tool (required by nvim-treesitter)
        imagemagick # Image format conversion (required by snacks.image)

        # Neovim Language Servers
        dockerfile-language-server # Dockerfile language server
        lua-language-server # Lua language server
        marksman # Markdown language server
        nixd # Nix language server
        panache # Markdown/Quarto/R Markdown language server, formatter, and linter
        quint-language-server # Quint language server
        rust-analyzer # Rust language server
        sqls # SQL language server
        typescript-language-server # TypeScript/JavaScript language server
        typos-lsp # Typos spell checker language server
        vscode-langservers-extracted # HTML/CSS/JSON/ESLint language servers
        vue-language-server # Vue.js language server (Volar)
        bash-language-server # Bash/Shell language server
        yaml-language-server # YAML language server

        # Neovim Formatters & Linters
        shellcheck # Shell script linter
        nixfmt # Nix formatter
        stylua # Lua formatter
        typos # Source code spell checker
      ])
      ++ [
        inputs.nixpkgs-arbitre.legacyPackages.${pkgs.stdenv.hostPlatform.system}.arbitre # GitHub Actions workflow linter
      ]
      # Built against llm-agents' own pinned nixpkgs so binaries come from
      # cache.numtide.com; do NOT route these through our nixpkgs (see the
      # llm-agents input comment in flake.nix).
      ++ (with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
        claude-code # Anthropic Claude Code CLI
        codex # Codex CLI
        herdr # Terminal workspace manager for AI coding agents
        agent-browser # Headless browser
      ]);
  };

  # nvim-treesitter has no Quint parser, so install the nixpkgs grammar into
  # the same site directory that nvim-treesitter uses as its install_dir.
  xdg.dataFile = {
    "nvim/site/parser/quint.so".source = "${tree-sitter-quint}/parser";
    "nvim/site/queries/quint/highlights.scm".source = "${tree-sitter-quint}/queries/highlights.scm";
  };
}
