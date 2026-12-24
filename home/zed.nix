{ pkgs, ... }:

{
  # Settings di-merge ke ~/.config/zed/settings.json (bukan symlink), jadi
  # perubahan dari dalam Zed tetap tersimpan. Key yang ada di sini menang
  # setiap `home-manager switch`.
  programs.zed-editor = {
    enable = true;

    extraPackages = with pkgs; [ nil nixd clang-tools ];

    extensions = [
      "colored-zed-icons-theme"
      "csharp"
      "csv"
      "discord-presence"
      "dockerfile"
      "emmet"
      "env"
      "git-firefly"
      "glsl"
      "html"
      "html-snippets"
      "java"
      "java-eclipse-jdtls"
      "javascript-snippets"
      "kotlin"
      "latex"
      "make"
      "neocmake"
      "nextjs-react-snippets"
      "nix"
      "php"
      "powershell"
      "react-snippets-es7"
      "react-typescript-snippets"
      "scss"
      "sql"
      "tokyo-night"
      "toml"
      "typescript-snippets"
      "vscode-icons"
      "wakatime"
      "windows-batch"
      "xml"
    ];

    userSettings = {
      base_keymap = "VSCode";
      ui_font_size = 16;
      buffer_font_size = 15;
      theme = {
        mode = "dark";
        light = "One Light";
        dark = "Tokyo Night Storm";
      };
      icon_theme = {
        mode = "dark";
        light = "Zed (Default)";
        dark = "VSCode Icons for Zed (Light)";
      };
      minimap = {
        show = "always";
        thumb = "always";
      };
      cli_default_open_behavior = "existing_window";

      project_panel.dock = "left";
      outline_panel.dock = "left";
      collaboration_panel.dock = "left";
      git_panel.dock = "left";

      edit_predictions.provider = "zed";
      agent = {
        dock = "right";
        commit_message_model = {
          provider = "MyRouter";
          model = "openai/gpt-oss-120b";
        };
        commit_message_instructions = "Use Conventional Commits format: <type>(<scope>): <description>. Keep it short and in English.";
      };

      agent_servers = {
        claude-acp = {
          type = "registry";
          default_config_options = {
            model = "opus";
            effort = "high";
            mode = "auto";
            fast = false;
          };
          favorite_config_option_values.mode = [ "auto" ];
        };
        codex-acp = {
          type = "registry";
          default_config_options = {
            collaboration_mode = "default";
            reasoning_effort = "max";
            model = "gpt-6-luna";
          };
        };
        opencode = {
          type = "registry";
          default_config_options = {
            mode = "build";
            effort = "max";
            model = "openrouter/meta/muse-ember-1.1:free";
          };
        };
        antigravity-acp.type = "registry";
        github-copilot-cli.type = "registry";
      };

      # API key tidak disimpan di sini; Zed akan memintanya dan menaruhnya di
      # keyring.
      language_models.openai_compatible.MyRouter = {
        api_url = "https://router.ilmeee.com/api/v1";
        available_models = [
          {
            name = "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning";
            display_name = "Nemotron 3 Nano (Reasoning)";
            max_tokens = 128000;
          }
          {
            name = "nvidia/nemotron-3-ultra-550b-a55b";
            display_name = "Nemotron 3 Ultra 550B";
            max_tokens = 128000;
          }
        ];
      };

      lsp.discord_presence.initialization_options = {
        git_integration = false;
        details = "In {workspace}";
        state = "Working on {filename} (line {line_number})";
        large_image = "{base_icons_url}/{language:lo}.png";
        large_text = "{language}";
        small_image = "{base_icons_url}/zed.png";
        small_text = "Zed Editor";
      };
    };
  };
}
