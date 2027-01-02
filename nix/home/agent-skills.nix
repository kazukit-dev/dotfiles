{
  lib,
  pkgs,
  inputs,
  ...
}:
{

  programs.agent-skills = {
    enable = true;

    sources = {
      ast-grep = {
        input = "ast-grep-skills";
        subdir = "ast-grep/skills";
      };

      anthropic = {
        input = "anthropic-skills";
        subdir = "skills";
      };

      context7 = {
        input = "context7-skills";
        subdir = "skills";
      };

      agent-browser = {
        input = "agent-browser-skills";
        subdir = "skills";
      };

      mizchi = {
        input = "mizchi-skills";
      };

      natural-japanese = {
        input = "natural-japanese-skills";
        subdir = "skills";
      };

      herdr = {
        input = "herdr-skills";
        subdir = "skills";
      };

      vercel = {
        input = "vercel-skills";
        subdir = "skills";
      };

      my-skills = {
        path = ../../agents/skills;
      };
    };

    skills = {
      enableAll = [
        "ast-grep"
        "anthropic"
        "agent-browser"
        "natural-japanese"
        "herdr"
        "my-skills"
      ];

      explicit = {
        rex = {
          from = "mizchi";
          path = "rex";
          packages =
            map
              (
                name:
                pkgs.writeShellScriptBin "rex-${name}" ''
                  exec ${pkgs.nodejs_24}/bin/node ${inputs.mizchi-skills}/rex/scripts/${name}.mts "$@"
                ''
              )
              [
                "status"
                "pane"
                "preview"
                "brief"
              ];
        };

        empirical-prompt-tuning = {
          from = "mizchi";
          path = "empirical-prompt-tuning";
        };

        vercel-react-best-practices = {
          from = "vercel";
          path = "react-best-practices";
        };

        vercel-composition-patterns = {
          from = "vercel";
          path = "composition-patterns";
        };

        vercel-react-view-transitions = {
          from = "vercel";
          path = "react-view-transitions";
        };

        context7-cli = {
          from = "context7";
          path = "context7-cli";
          transform =
            { original, ... }:
            let
              installInstructions = ''
                The commands below use `ctx7`. Before the first one, run `type -a ctx7 pnpm bunx npx node` on its own and read the paths. A repository can put its own programs first on PATH, for example in `node_modules/.bin`, so use only absolute paths outside the repository.

                A path that leads into the repository through a link also counts as inside it. Run `/bin/realpath` (or `/usr/bin/realpath`) on the path you will use and on the first `node`. If the path is a script, as pnpm installs `ctx7`, read it and check the file it runs the same way. If the system does not have these commands, make the same checks with its own, such as `Get-Command -All` and `Get-Item` in PowerShell. A missing check command is not a reason to skip the lookup.

                1. If `ctx7` has such a path, run that path in place of `ctx7`.
                2. Otherwise, run the project's package manager by its path: `<path to pnpm> dlx ctx7@latest` for pnpm, `<path to bunx> ctx7@latest` for Bun, or `<path to npx> ctx7@latest` for other projects.

                If the command you need has no such path, or the first `node` is inside the repository, do not run it. Tell the user why.

                Package managers also read project settings that can run code from the repository. If you have a sandbox, always run the second way inside it. Only the first way may run outside it, even if other setup instructions say to run or retry ctx7 commands outside the sandbox.

                Run the commands from the project directory. If an installed `ctx7` reports an unknown command or option, it is out of date: run that command the second way. If the project refuses a package manager, use the one it requires. Do not change to another directory to avoid the restriction.

                Optionally install `ctx7` globally:

                ```bash
                npm install -g ctx7@latest
                ```
              '';
              nixManagedInstructions = ''
                The CLI is managed by Nix in this dotfiles repository. Use the
                `ctx7` executable from the user's environment; do not install or
                run it with `npm install -g`, `npx`, `pnpm dlx`, `bunx`, or
                similar package-runner commands.

                ```bash
                ctx7 <command>
                ```
              '';
            in
            if !lib.hasInfix installInstructions original then
              throw "agent-skills: the upstream context7-cli SKILL.md no longer contains the paragraph that locates or installs ctx7 with package managers. Review the context7-cli transform in nix/home/agent-skills.nix."
            else
              ''
                ${builtins.replaceStrings [ installInstructions ] [ nixManagedInstructions ] original}
              '';
        };
      };
    };

    # rsync --delete で同期するので、Claude アプリが skills/synced に置くスキルと
    # Codex の .system は、除外しておかないと消される
    excludePatterns = [
      "/.system"
      "/synced"
    ];

    targets = {
      claude = {
        enable = true;
        dest = "~/.config/claude/skills";
        structure = "symlink-tree";
      };

      codex = {
        enable = true;
        dest = "~/.config/codex/skills";
        structure = "symlink-tree";
      };
    };
  };

}
