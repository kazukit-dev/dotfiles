_: {
  programs.codex = {
    enable = true;
    # 本体は packages.nix で llm-agents から入れている
    package = null;
    # Codex は信頼したプロジェクトや hooks の信頼状態を config.toml に書き込むので、
    # 読み取り専用にせず、宣言した値を switch のたびにマージする
    mutableSettings = true;

    settings = {
      model = "gpt-6.1-sol";
      model_reasoning_effort = "medium";
      personality = "pragmatic";
      service_tier = "default";

      # --approve-for-me と同じ組み合わせ。承認が要る操作は人に聞かずに自動レビューに判断させる
      approvals_reviewer = "auto_review";
      approval_policy = "on-request";
      sandbox_mode = "workspace-write";

      # ローカルの otel-lgtm（nix run .#lgtm）に送る。プロンプトの本文は送らない
      otel = {
        exporter.otlp-grpc.endpoint = "http://localhost:4317";
        log_user_prompt = false;
      };

      # env_vars を外さない。Codex は stdio の MCP サーバーに HOME や PATH など最低限の変数しか渡さず、
      # NPM_CONFIG_* が届かないと npx が ~/.npm と ~/.npmrc を使う
      mcp_servers =
        let
          # @latest が公開直後の版を選ばないよう、公開から 7 日たった版だけを使う
          npmEnv.NPM_CONFIG_MIN_RELEASE_AGE = "7";
          npmEnvVars = [
            "NPM_CONFIG_CACHE"
            "NPM_CONFIG_USERCONFIG"
          ];
        in
        {
          chrome-devtools = {
            command = "npx";
            args = [ "chrome-devtools-mcp@latest" ];
            env = npmEnv;
            env_vars = npmEnvVars;
          };
          playwright = {
            command = "npx";
            args = [ "@playwright/mcp@latest" ];
            env = npmEnv;
            env_vars = npmEnvVars;
          };
        };
    };
  };
}
