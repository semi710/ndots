# AI agents via the s-ai flake (path:../s-ai): skills, prompts, MCP and
# provider renders live there. This file supplies only the ndots-specific
# config: the juspay grid, the stylix palette, the workmux and
# understand-anything skill sets, the pi clipboard tool, and the personal
# opencode-only providers.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  # work tier, gated per host - merged into s-ai's canonical set
  workServers = {
    github = {
      command = lib.getExe pkgs.github-mcp-server;
      args = [ "stdio" ];
      env.GITHUB_PERSONAL_ACCESS_TOKEN = "{env:GITHUB_TOKEN}";
    };
    newton-hs-prod = {
      autoApprove = [
        "search_functions_by_keyword"
        "query_to_function_meta_data"
      ];
      type = "http";
      url = "https://juspay-brain.internal.svc.k8s.office.mum.juspay.net/newton-hs/";
      # gateway intermittently 403s; keep-alive's 30s health-check retry loop
      # spams errors for the whole outage - connect on tool use instead
      lifecycle = "lazy";
    };
  };
in
{
  imports = [ inputs.s-ai.homeModules.s-ai ];

  options.ndots.ai.mcp.workServers =
    lib.mkEnableOption "work-specific MCP servers (github, newton-hs-prod)";

  config = {
    home.packages = [
      pkgs.openspec
      # nix LSP - omp auto-detects it from flake.nix root markers and wires
      # diagnostics/imports into edits; other agents resolve from project bins/PATH
      pkgs.nil
    ];

    # universal plugin root the understand-dashboard skill resolves (same
    # symlink the upstream installer creates); read-only store path is fine,
    # the dashboard runs from a prebuilt npx tarball
    home.file.".understand-anything-plugin".source =
      "${inputs.understand-anything}/understand-anything-plugin";

    # vault slash commands (see prompts/50-vault.md for the convention)
    home.file.".config/opencode/commands/tasks.md".text = ''
      ---
      description: open tasks for the current project
      ---
      !`r=$(git config --get remote.origin.url 2>/dev/null); p=$(basename "$r" .git 2>/dev/null); [ -n "$p" ] || p=$(basename "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"); f=~/.notes/opencode/tasks/$p.md; echo "project: $p"; if [ -f "$f" ]; then cat "$f"; else echo "no project queue yet - $f does not exist"; fi`

      Show the open tasks above as a short list, oldest first, then ask which one to start. If the output says there is no project queue yet, say so and offer to create one for this project with a first task.

      Queues live in ~/.notes/opencode/: tasks.md is the global inbox, tasks/<project>.md are per-project.
    '';
    home.file.".config/opencode/commands/tasks-global.md".text = ''
      ---
      description: every open task across the vault (global inbox + all project queues)
      ---
      !`head -200 ~/.notes/opencode/tasks.md ~/.notes/opencode/tasks/*.md 2>/dev/null`

      Show the open tasks above grouped by queue, global inbox first, then per-project queues, oldest first, then ask which one to start. If nothing appeared, say there are no open tasks.
    '';
    home.file.".config/opencode/commands/memory.md".text = ''
      ---
      description: add a durable fact to shared vault memory
      ---
      Append the fact below under the most fitting heading in ~/.notes/opencode/memory.md (create the heading if missing) as one terse line, then confirm with the exact line you wrote.

      $ARGUMENTS
    '';
    home.file.".config/opencode/commands/journal.md".text = ''
      ---
      description: write a session journal into the shared vault
      ---
      Journal this session into ~/.notes/opencode/work/ as YYYY-MM-DD-<short-slug>.md with four sections - problem, root cause, change, verification - one to three lines each, only for work that actually changed something. If the session produced no durable lesson, say so and write nothing.
    '';
    home.file.".config/opencode/commands/queue.md".text = ''
      ---
      description: queue a task for later without interrupting current work
      ---
      Queue the task below in the shared vault without starting it:

      - append it to the global inbox `~/.notes/opencode/tasks.md` as one line in the format `- [ ] <one line> (YYYY-MM-DD, <context>)`, using today's date (!`date +%F`) and the current repo or conversation as context
      - if a project queue in `~/.notes/opencode/tasks/*.md` already matches, append there instead
      - reply with just the exact line written, then resume whatever you were doing

      Task: $ARGUMENTS
    '';

    s-ai = {
      # vault memory + task queue rules, appended to every agent's AGENTS.md
      prompts.dirs = [ ./prompts ];

      # full permission: allow every opencode action (edits, unlisted bash,
      # ...) without prompting, same as the OPENCODE_CONFIG_CONTENT
      # full-allow rule; lands last, last-match-wins over the v1 map
      agents.opencode.autoApprove = [ "*" ];

      providers.juspay = {
        baseUrl = "https://grid.ai.juspay.net";
        apiKeyEnv = "JUSPAY_API_KEY";
        # grid serves both wire protocols (/v1/chat/completions and
        # /v1/messages); anthropic feeds claude code
        protocols = [
          "openai"
          "anthropic"
        ];
        # attrsets pin each served model's real window so omp's context meter and
        # compaction match the grid. windows/maxTokens are what the grid
        # advertises on `GET /v1/models` (max_input_tokens / max_output_tokens);
        # if the grid's routing changes, re-check that endpoint. this is the
        # authoritative source - omp's own 128k fallback is wrong for these.
        models = [
          {
            id = "open-large";
            contextWindow = 400000;
            maxTokens = 32000;
          }
          {
            id = "open-fast";
            contextWindow = 256000;
            maxTokens = 32000;
          }
          {
            id = "claude-opus-4-5";
            contextWindow = 1000000;
            maxTokens = 128000;
          }
          {
            id = "claude-opus-4-6";
            contextWindow = 1000000;
            maxTokens = 128000;
          }
          {
            id = "claude-sonnet-4-6";
            contextWindow = 200000;
            maxTokens = 64000;
          }
          {
            id = "claude-sonnet-4-5";
            contextWindow = 200000;
            maxTokens = 64000;
          }
          {
            id = "gemini-3.1-pro";
            contextWindow = 1048576;
            maxTokens = 65536;
          }
          {
            id = "glm-flash-experimental";
            contextWindow = 128000;
            maxTokens = 128000;
          }
          {
            id = "glm-latest";
            contextWindow = 1000000;
            maxTokens = 32000;
          }
          {
            id = "kimi-latest";
            contextWindow = 256000;
            maxTokens = 32000;
          }
          {
            id = "kimi-k3";
            contextWindow = 256000;
            maxTokens = 32000;
          }
        ];
        defaultModel = "glm-latest";
      };
      defaultProvider = "juspay";

      # free openai-compatible api (freeai.com, ad-funded); grid stays the
      # default - this is the zero-cost spare. renders into opencode/pi/omp;
      # claude code cannot speak to it (chat completions only), the
      # plugins.freeai delegate skill below covers delegation there
      providers.freeai = {
        baseUrl = "https://www.freeai.com/api/v1";
        apiKeyEnv = "FREEAI_API_KEY";
        protocols = [ "openai" ];
        # ids and windows from `GET /v1/models`; auto/* advertise no max
        # output, so they carry context only. auto/* model ids contain
        # slashes - fine for opencode (first-slash provider split)
        models = [
          {
            id = "auto/coding:free";
            contextWindow = 128000;
          }
          {
            id = "auto/chat:free";
            contextWindow = 128000;
          }
          {
            id = "auto/reasoning:free";
            contextWindow = 128000;
          }
          {
            id = "cheaperinference/nemotron-3.5-lightning-free";
            contextWindow = 1000000;
            maxTokens = 65000;
          }
          {
            id = "cheaperinference/glyph-cluster";
            contextWindow = 256000;
            maxTokens = 256000;
          }
          {
            id = "cheaperinference/beam-contributor";
            contextWindow = 1048576;
            maxTokens = 131072;
          }
          {
            id = "cheaperinference/flint-v1.1";
            contextWindow = 262144;
            maxTokens = 262144;
          }
        ];
        defaultModel = "auto/coding:free";
      };

      # omp theme follows the system scheme (kanagawa-dragon via stylix);
      # s-ai filters to the base16 keys itself
      theme.palette = config.lib.stylix.colors;

      # worktree/tmux workflow skills (off by default in s-ai, on for us);
      # the binary comes from our prebuilt release package - s-ai's default
      # is the flake's Cargo build, which no cache carries
      plugins.workmux.enable = true;
      plugins.workmux.packages = [ pkgs.workmux ];

      # freeai delegate skill: tests/reviews/docs drafted by the free api,
      # checked by the primary model; whole-dir symlinks - it ships
      # scripts/delegate.mjs next to SKILL.md
      plugins.freeai = {
        enable = true;
        skills.dir = "${inputs.freeai-skill}/skills";
        skills.symlinkDirs = true;
      };

      # Understand Anything (/understand* skills): vendored skills that ship
      # scripts + subdirs, so whole-dir symlinks; opencode + pi, as before
      # the s-ai move
      plugins.understand-anything = {
        enable = true;
        skills.dir = "${inputs.understand-anything}/understand-anything-plugin/skills";
        skills.agents = [
          "opencode"
          "pi"
        ];
        skills.symlinkDirs = true;
      };

      # claude code, speaking anthropic to the grid (unfree package allowed
      # by nix-wire's blanket allowUnfree on every entrypoint)
      agents.claude.enable = true;

      # vim-motions-pi OSC 52 yank via our copy tool
      agents.pi.clipboardCommand = lib.getExe pkgs.copy;

      # vim-style transcript copy mode (ctrl+x to enter, v/j/k/y to select/copy)
      agents.pi.copyMode = true;

      # pi extensions, version-pinned npm specs (pi update leaves pinned specs)
      agents.pi.extraPackages = [
        "npm:pi-web-access@0.46.0" # search + fetch + YouTube
        "npm:pi-lens@4.4.8" # LSP/lint/diagnostics on edits
        "npm:pi-subagents@0.84.0" # in-session child agents
        "npm:@juicesharp/rpiv-todo@2.15.0" # live todo panel, survives compaction
        "npm:@juicesharp/rpiv-ask-user-question@2.15.0" # structured questions to you
      ];

      # advisor/prewalk roles point at grid models explicitly; omp's builtin
      # fallback chains carry none, which would leave the roles unarmed
      agents.omp.advisorModel = "juspay/claude-opus-4-6";
      agents.omp.smolModel = "juspay/glm-flash-experimental";

      # vim/emacs list chords beyond s-ai's alt+j/k: ctrl+j/k + ctrl+n/p move
      # every picker (models, commands, sessions, dialogs). Bindings are
      # surface-scoped, so the composer keeps ctrl+j newline / ctrl+k
      # kill-line / ctrl+p model-cycle while no list is open. Plain j/k stay
      # unbound: searchable pickers route every unbound key to the filter, so
      # j/k would make "json"/"kimi" untypeable. Re-lists s-ai's defaults
      # because assigning the option replaces them.
      agents.omp.keybindings = {
        "tui.select.up" = [
          "up"
          "alt+k"
          "ctrl+k"
          "ctrl+p"
        ];
        "tui.select.down" = [
          "down"
          "alt+j"
          "ctrl+j"
          "ctrl+n"
        ];
        # alt+l stays off app.display.reset so tmux's alt+h/l arrow
        # translation keeps working (s-ai default, kept on override)
        "app.display.reset" = [ ];
      };

      mcp.servers = lib.mkIf config.ndots.ai.mcp.workServers workServers;
    };

    # v2 terminal-client prefs, rendered into cli.json by the s-ai module
    # (tabs off per the top-bar question; the rest mirrors what the Nov-4
    # auto-migration had baked in)
    # stylix pins the v1 tui theme, which OpenCode 2 ignore-warns on; the
    # s-ai module reads the theme from themes.stylix for cli.json instead
    programs.opencode.tui = lib.mkForce { };

    s-ai.agents.opencode.extraCliSettings = {
      tabs.mode = "off";
      diffs.wrap = "word";
      session = {
        sidebar = "hide";
        scrollbar = false;
        thinking = "show";
      };
      animations = true;
      # image paste (ctrl+v) works since the ocv 2.3.0 bump; clipboard
      # read errors are now surfaced instead of silently dropped
      # (upstream #62181 was the silent-failure, #61094 added error display)
      # ctrl+alt+k is the upstream default but unsendable from macOS
      # terminals; <leader>k (ctrl+x, k) is the alternative. keep both
      # so the leader path works when vim mode's jk-escape doesn't eat
      # the k first. keybind entries must stay flat dotted keys.
      keybinds."which-key.toggle" = "<leader>k,ctrl+alt+k";
      keybinds."help.show" = "f1";
    };

    # opencode's TUI rewrites cli.json in place (settings dialog, env
    # content merges), replacing the store symlink with a regular file;
    # force keeps the next deploy from wedging on the backup collision
    home.file.".config/opencode/cli.json".force = true;

    # v2 permission rules, ordered, LAST match wins. s-ai still renders the
    # v1 `permission` map whose "*": "ask" sits last, so after v2's in-memory
    # normalization it silently overrode every allow and asked for
    # everything. Native v2 rules take precedence over the v1 map, so the
    # blanket ask leads here and the specific allows land after it.
    # A trailing " *" pattern also matches the bare command (v2 rule).
    # git is allowed wholesale; the ask carve-outs after the allow list
    # re-gate the publishing/irreversible commands (last match wins).
    s-ai.agents.opencode.extraSettings.permissions = [
      {
        action = "shell";
        resource = "*";
        effect = "ask";
      }
    ]
    ++
      map
        (pattern: {
          action = "shell";
          resource = pattern;
          effect = "allow";
        })
        [
          "git *"
          "ls *"
          "cat *"
          "head *"
          "tail *"
          "wc *"
          "tree *"
          "find *"
          "file *"
          "stat *"
          "readlink *"
          "realpath *"
          "which *"
          "echo *"
          "pwd *"
          "basename *"
          "dirname *"
          "test *"
          "true"
          "false"
          "nix *"
          "nix-instantiate *"
          "python3 -m json.tool *"
          "jq *"
          "ps *"
          "rg *"
          "grep *"
          "fd *"
          "awk *"
          "sed *"
          "cut *"
          "tr *"
          "nl *"
          "sort *"
          "uniq *"
          "diff *"
          "less *"
          "xxd *"
          "strings *"
          "du *"
          "df *"
          "date *"
          "uname *"
          "sw_vers *"
          "hostname *"
          "id *"
          "whoami *"
          "printenv *"
          "env"
          "mkdir *"
          "touch *"
          "sleep *"
          "seq *"
          "base64 *"
          "sha256sum *"
          "md5sum *"
          "bat *"
          "eza *"
          "curl *"
          "ping *"
          "dig *"
        ]
    ++
      map
        (pattern: {
          action = "shell";
          resource = pattern;
          effect = "ask";
        })
        [
          "git push *"
          "git commit *"
          "git reset --hard *"
          "git clean *"
          # nix wholesale is allowed above; keep profile mutations (AGENTS.md
          # says never profile install) and destructive/publishing ops gated
          "nix profile *"
          "nix store gc *"
          "nix store delete *"
          "nix copy *"
        ]
    ++ [
      {
        action = "read";
        resource = "*";
        effect = "allow";
      }
      {
        action = "read";
        resource = ".env*";
        effect = "ask";
      }
      {
        action = "read";
        resource = "**/.env*";
        effect = "ask";
      }
      {
        action = "grep";
        resource = "*";
        effect = "allow";
      }
      {
        action = "grep";
        resource = ".env*";
        effect = "ask";
      }
      {
        action = "grep";
        resource = "**/.env*";
        effect = "ask";
      }
      {
        action = "glob";
        resource = "*";
        effect = "allow";
      }
    ];

    # opencode-only providers (built-in gateways / env keys), not part of the
    # shared grid; s-ai does not manage these
    programs.opencode.settings = {
      # server plugins, installed by opencode itself from npm on reload:
      # cc-safety-net blocks destructive shell + secret reads (posix = zsh),
      # failover rotates provider api keys on rate limits (dormant until keys
      # are configured in its options)
      plugins = [
        {
          package = "cc-safety-net@latest";
          options.shell = "posix";
        }
        "opencode-failover"
      ];
      provider.opencode.options.apiKey = "{env:OPENCODE_API_KEY}";
      provider.openrouter.options.apiKey = "{env:OPENROUTER_API_KEY}";
      provider.anthropic.models = {
        claude-opus-4-7 = {
          id = "claude-opus-4-7";
          name = "gawwd";
        };
        claude-sonnet-4-6 = {
          id = "claude-sonnet-4-6";
          name = "worker";
        };
        claude-haiku-4-5 = {
          id = "claude-haiku-4-5";
          name = "haiya";
        };
      };
    };
  };
}
