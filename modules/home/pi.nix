{
  programs.pi-coding-agent = {
    enable = true;
    # Pi writes back to settings.json (e.g. lastChangelogVersion), so keep it
    # writable and let Home Manager merge the declared defaults on activation.
    mutableSettings = true;
    settings = {
      defaultProvider = "opencode-go";
      # "DeepSeek V4.1 Flash 1214" (the plain id; the -fast variant is 1214 Fast).
      defaultModel = "deepseek-v4.1-flash";
      # Keep reasoning collapsed in the transcript unless toggled with ctrl+t.
      hideThinkingBlock = true;
      # Add codemode (JS script tool) next to the default read/bash/edit/write tools.
      defaultTools = [ "+codemode" ];
    };
  };

  # Auto-name Rex sessions/windows from the task instead of an AGENTS.md rule.
  home.file.".pi/agent/extensions/rex-task-name.ts".source = ./pi/rex-task-name.ts;

  # Show the branch's GitHub PR next to the project path (/pr-link to pin a session).
  home.file.".pi/agent/extensions/github-pr.ts".source = ./pi/github-pr.ts;

  # Slim footer (path, branch, PR, model) plus the /usage command.
  home.file.".pi/agent/extensions/usage.ts" = {
    source = ./pi/usage.ts;
    # Replace the hand-managed file that lived in ~/.pi/agent/extensions.
    force = true;
  };

  # /commit prompt template: stage changes and write the commit message.
  home.file.".pi/agent/prompts/commit.md".source = ./pi/prompts/commit.md;

  # /pr prompt template: push the branch and open a pull request.
  home.file.".pi/agent/prompts/pr.md".source = ./pi/prompts/pr.md;
}
