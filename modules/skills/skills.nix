# What barec and Claude Code know about these machines. barec reads ~/Vault/skills; vault-sync leaves out
# skills/fleet*, because machine.md differs by machine.
{
  home.base.home.file = {
    "Vault/skills/fleet/SKILL.md".source = ./fleet/SKILL.md;
    "Vault/skills/fleet-change/SKILL.md".source = ./fleet-change/SKILL.md;
    "Vault/skills/fleet-panes/SKILL.md".source = ./fleet-panes/SKILL.md;
    ".claude/skills/fleet/SKILL.md".source = ./fleet/SKILL.md;
    ".claude/skills/fleet-change/SKILL.md".source = ./fleet-change/SKILL.md;
    ".claude/skills/fleet-panes/SKILL.md".source = ./fleet-panes/SKILL.md;
  };
  home.pc.home.file."Vault/skills/fleet/machine.md".source = ./fleet/laptop.md;
  home.server.home.file."Vault/skills/fleet/machine.md".source = ./fleet/server.md;
}
