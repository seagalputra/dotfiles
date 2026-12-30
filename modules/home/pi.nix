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
    };
  };
}
