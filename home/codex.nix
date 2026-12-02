{ lib, ... }:
{
  programs.codex = {
    enable = true;
    # Preserve machine-local models, project trust, MCP settings, and app state.
    mutableSettings = true;
    settings = {
      sandbox_mode = "workspace-write";
      approval_policy = "on-request";
      approvals_reviewer = "auto_review";
    };
    skills = import ./agent-skills.nix { inherit lib; };
    rules.default = ../config/codex/default.rules;
  };
}
