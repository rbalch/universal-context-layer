#!/usr/bin/env bash
#
# dump-session.sh — Claude Code SessionEnd hook
#
# Reads transcript JSONL from a CC session, strips heavy tool results,
# and writes a trimmed markdown file to the vault inbox for processing.
#
# Input: JSON on stdin with { "session_id", "transcript_path", "cwd", ... }
# Output: ~/.nix-vault/inbox/YYYY-MM-DD-HHMMSS-{session_short}.md
#

set -euo pipefail

VAULT_DIR="${NIX_VAULT_DIR:-$HOME/.nix-vault}"
INBOX_DIR="$VAULT_DIR/inbox"
MIN_MESSAGES=5

# Read hook input from stdin
INPUT=$(cat)
TRANSCRIPT_PATH=$(echo "$INPUT" | jq -r '.transcript_path // empty')
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty')
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')

# Bail if no transcript
if [[ -z "$TRANSCRIPT_PATH" || ! -f "$TRANSCRIPT_PATH" ]]; then
    exit 0
fi

# Count meaningful messages (user + assistant, skip system/progress)
MSG_COUNT=$(jq -c 'select(.type == "user" or .type == "assistant")' "$TRANSCRIPT_PATH" | wc -l)
if (( MSG_COUNT < MIN_MESSAGES )); then
    exit 0
fi

# Ensure inbox exists
mkdir -p "$INBOX_DIR"

# Generate output filename
TIMESTAMP=$(date -u +"%Y-%m-%d-%H%M%S")
SESSION_SHORT="${SESSION_ID:0:8}"
OUTFILE="$INBOX_DIR/${TIMESTAMP}-${SESSION_SHORT}.md"

# Build the trimmed markdown
{
    # Frontmatter
    echo "---"
    echo "source: claude-code"
    echo "session: $SESSION_ID"
    echo "timestamp: $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
    echo "project: $CWD"
    echo "---"
    echo ""

    # Process each JSONL line
    while IFS= read -r line; do
        TYPE=$(echo "$line" | jq -r '.type // empty')
        ROLE=$(echo "$line" | jq -r '.message.role // empty')

        case "$TYPE" in
            user)
                # Extract text content from user messages
                CONTENT=$(echo "$line" | jq -r '
                    .message.content
                    | if type == "string" then .
                      elif type == "array" then
                        [.[] | select(.type == "text") | .text] | join("\n")
                      else empty
                      end
                ')
                if [[ -n "$CONTENT" ]]; then
                    echo "## Human"
                    echo "$CONTENT"
                    echo ""
                fi
                ;;

            assistant)
                # Extract text content, skip tool_use blocks' full input
                CONTENT=$(echo "$line" | jq -r '
                    .message.content
                    | if type == "string" then .
                      elif type == "array" then
                        [.[]
                         | if .type == "text" then .text
                           elif .type == "tool_use" then
                             "**Tool: \(.name)**" +
                             (if .input.command then " — `\(.input.command[0:120])`"
                              elif .input.file_path then " — \(.input.file_path)"
                              elif .input.pattern then " — \(.input.pattern)"
                              else ""
                              end)
                           else empty
                           end
                        ] | join("\n\n")
                      else empty
                      end
                ')
                if [[ -n "$CONTENT" ]]; then
                    echo "## Assistant"
                    echo "$CONTENT"
                    echo ""
                fi
                ;;

            # Skip tool_result, progress, system, etc — that's where the bloat lives
        esac
    done < "$TRANSCRIPT_PATH"

} > "$OUTFILE"

# Verify we actually wrote something meaningful
FILESIZE=$(wc -c < "$OUTFILE")
if (( FILESIZE < 200 )); then
    rm -f "$OUTFILE"
    exit 0
fi

echo "Dumped session $SESSION_SHORT to vault inbox"
