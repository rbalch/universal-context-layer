# Universal Context Layer

Passive knowledge extraction pipeline for [OpenClaw](https://openclaw.com). Captures tribal knowledge from coding sessions — patterns, conventions, architectural decisions — into a queryable markdown vault.

## How It Works

```
Claude Code session ends
  → SessionEnd hook strips bloat, dumps transcript to inbox/
  → vault-processor agent (cron, every ~3h) reads inbox/
  → Extracts reusable patterns → ~/.nix-vault/patterns/
  → Nix queries patterns/ during active conversations
```

## Components

| Component | Location | Purpose |
|-----------|----------|---------|
| `bin/dump-session.sh` | `~/.nix-vault/bin/` | CC SessionEnd hook — strips tool results, dumps trimmed transcript to inbox |
| `processor-workspace/` | `~/.openclaw/workspace-vault-processor/` | OpenClaw agent workspace for the vault processor |
| `config-examples/` | Reference only | Hook config, cron job, openclaw.json snippets |

## Setup

### 1. Create the vault

```bash
mkdir -p ~/.nix-vault/{inbox,patterns,bin}
cp bin/dump-session.sh ~/.nix-vault/bin/
chmod +x ~/.nix-vault/bin/dump-session.sh
```

### 2. Configure the Claude Code hook

Merge `config-examples/settings-hook.json` into `~/.claude/settings.json`.

Optionally set the timeout env var (default 1.5s is too short):
```bash
export CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS=30000
```

### 3. Create the processor agent

```bash
cp -r processor-workspace/ ~/.openclaw/workspace-vault-processor/
```

Add the agent to `~/.openclaw/openclaw.json` — see `config-examples/openclaw-agent.json`.

### 4. Create the cron job

```bash
openclaw cron add \
  --name "Process vault inbox" \
  --cron "0 */3 * * *" \
  --agent vault-processor \
  --session isolated \
  --message "Check ~/.nix-vault/inbox/ for new session dumps. Process any you find — extract patterns, file them, clean up. If you found anything notable, summarize it. If inbox is empty or nothing notable, say 'Nothing notable.'" \
  --announce \
  --channel slack \
  --to "channel:C0AL23KE1DZ" \
  --timeout 120
```

### 5. Update Nix's AGENTS.md

Append the contents of `config-examples/nix-agents-section.md` to `~/.openclaw/workspace/AGENTS.md`.

## Vault Structure

```
~/.nix-vault/
├── inbox/              ← raw session dumps (deleted after processing)
├── patterns/           ← the knowledge base
│   ├── 001-always-register-queues-in-queue-yaml.md
│   ├── 002-use-add-to-panels-not-panels-override.md
│   └── ...
├── bin/
│   └── dump-session.sh
└── .processing-log     ← audit trail
```

### Pattern File Format

Filenames are descriptive — `ls patterns/` gives an instant overview of all known rules. The filesystem IS the search index.

```markdown
---
source: claude-code
domain: django, migrations
learned: 2026-04-06
---

When adding a new migration type to MIGRATION_TOOL_TASK_MAPPING, the corresponding
queue must exist in queue.yaml or the task will silently fail in production.
```

## Future Sources

- **Gerrit code reviews** — Gemini hook/skill extracts review comments, rsync to inbox
- **Gemini CLI / Copilot** — same inbox format, different hook mechanisms
- **Tier 2 search** — ChromaDB/LanceDB vector embeddings when patterns/ outgrows `ls`
