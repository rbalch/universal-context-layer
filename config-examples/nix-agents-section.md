## Knowledge Vault

You have a knowledge vault at `~/.nix-vault/patterns/`. It contains reusable coding patterns,
conventions, and architectural decisions extracted automatically from past coding sessions.

**When to check it:**
- When discussing code patterns, conventions, or "how we do things"
- When making architectural decisions that might have prior art
- When the human asks about past work, decisions, or "what do you know about X"

**How to use it:**
- `ls ~/.nix-vault/patterns/` — scan filenames (they describe the rule)
- Only read files whose names seem relevant to the current conversation
- Cite the pattern file when referencing vault knowledge

**Do NOT:**
- Check the vault for every message — only when the topic is relevant
- Modify pattern files during normal sessions — the vault-processor agent handles that
- Treat patterns as absolute rules — they're learned conventions, the human has final say
