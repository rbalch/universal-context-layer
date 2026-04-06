# Universal Context Layer

## What This Is

A passive knowledge extraction pipeline for OpenClaw. Captures tribal knowledge from coding sessions into a markdown vault that Nix (the OpenClaw agent) can query.

## Repo Structure

```
bin/dump-session.sh              ← Claude Code SessionEnd hook script
processor-workspace/             ← OpenClaw agent workspace files for vault-processor
  ├── IDENTITY.md
  ├── SOUL.md
  └── AGENTS.md                  ← Core processing instructions
config-examples/                 ← Reference configs (not deployed directly)
  ├── settings-hook.json         ← CC hook config for ~/.claude/settings.json
  ├── openclaw-agent.json        ← Agent entry for openclaw.json
  ├── cron-job.json              ← Cron job definition
  └── nix-agents-section.md      ← Section to add to Nix's AGENTS.md
```

## Deployment Targets

These files get copied to specific locations on the OpenClaw box:

| Source | Destination |
|--------|-------------|
| `bin/dump-session.sh` | `~/.nix-vault/bin/dump-session.sh` |
| `processor-workspace/*` | `~/.openclaw/workspace-vault-processor/` |
| `config-examples/settings-hook.json` | Merge into `~/.claude/settings.json` |
| `config-examples/openclaw-agent.json` | Add to `agents.list` in `~/.openclaw/openclaw.json` |
| `config-examples/nix-agents-section.md` | Append to `~/.openclaw/workspace/AGENTS.md` |

## Key Design Decisions

- **No plugin needed.** Filesystem IS the API. Agent reads/writes markdown files directly.
- **Minimal hook transform.** Strip tool result bodies from CC transcripts (~90% size reduction) but keep conversation structure. Let the processor agent handle intelligence.
- **ADR-style patterns.** One principle per file, filename IS the rule, `ls` IS the search.
- **Separate processor agent.** Clean isolation from Nix's main session. Own workspace, cron-triggered, isolated sessions.
