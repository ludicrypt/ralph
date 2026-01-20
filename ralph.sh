#!/bin/bash
# Ralph Wiggum - Long-running AI agent loop
# Usage: ./ralph.sh [--cli <name>] [max_iterations]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRD_FILE="$SCRIPT_DIR/prd.json"
PROGRESS_FILE="$SCRIPT_DIR/progress.txt"
ARCHIVE_DIR="$SCRIPT_DIR/archive"
LAST_BRANCH_FILE="$SCRIPT_DIR/.last-branch"
CLI_CONFIG_FILE="$SCRIPT_DIR/cli-config.json"

# ═══════════════════════════════════════════════════════════════════════════
# CLI Selection Functions
# ═══════════════════════════════════════════════════════════════════════════

# Get a CLI config value using jq
get_cli_config() {
  local cli_name="$1"
  local field="$2"
  jq -r ".clis.\"$cli_name\".\"$field\" // empty" "$CLI_CONFIG_FILE" 2>/dev/null
}

# Get the default CLI from config
get_config_default() {
  jq -r '.default // "claude"' "$CLI_CONFIG_FILE" 2>/dev/null
}

# Get list of supported CLIs
get_supported_clis() {
  jq -r '.clis | keys | join(", ")' "$CLI_CONFIG_FILE" 2>/dev/null
}

# Determine which CLI to use (priority: arg > env > config > fallback)
get_active_cli() {
  if [ -n "$CLI_ARG" ]; then
    echo "$CLI_ARG"
  elif [ -n "$RALPH_CLI" ]; then
    echo "$RALPH_CLI"
  elif [ -f "$CLI_CONFIG_FILE" ]; then
    get_config_default
  else
    echo "claude"
  fi
}

# Validate that the CLI is supported and installed
validate_cli() {
  local cli_name="$1"

  # Check if CLI is in config
  if [ -f "$CLI_CONFIG_FILE" ]; then
    local cmd=$(get_cli_config "$cli_name" "command")
    if [ -z "$cmd" ]; then
      echo "Error: Unknown CLI '$cli_name'"
      echo "Supported CLIs: $(get_supported_clis)"
      exit 1
    fi
  else
    echo "Warning: cli-config.json not found, using defaults"
  fi

  # Check if CLI command is installed
  local cmd=$(get_cli_config "$cli_name" "command")
  cmd="${cmd:-$cli_name}"

  if ! command -v "$cmd" &> /dev/null; then
    echo "Error: CLI '$cmd' is not installed or not in PATH"
    echo "Please install $cli_name and try again"
    exit 1
  fi
}

# Build the full CLI command for execution
build_cli_command() {
  local cli_name="$1"
  local prompt_file="$2"

  local cmd=$(get_cli_config "$cli_name" "command")
  local auto_approve=$(get_cli_config "$cli_name" "auto_approve_flags")
  local pipe_flag=$(get_cli_config "$cli_name" "pipe_flag")

  # Fallback defaults if config not found
  cmd="${cmd:-$cli_name}"

  # Build the command
  local full_cmd="cat \"$prompt_file\" | $cmd"

  if [ -n "$auto_approve" ]; then
    full_cmd="$full_cmd $auto_approve"
  fi

  if [ -n "$pipe_flag" ]; then
    full_cmd="$full_cmd $pipe_flag"
  fi

  echo "$full_cmd"
}

# ═══════════════════════════════════════════════════════════════════════════
# Argument Parsing
# ═══════════════════════════════════════════════════════════════════════════

CLI_ARG=""
MAX_ITERATIONS=10

while [[ $# -gt 0 ]]; do
  case $1 in
    --cli)
      CLI_ARG="$2"
      shift 2
      ;;
    --help|-h)
      echo "Usage: ./ralph.sh [--cli <name>] [max_iterations]"
      echo ""
      echo "Options:"
      echo "  --cli <name>    Use specified CLI (claude, codex, gemini, copilot, opencode, amp)"
      echo "  max_iterations  Maximum number of iterations (default: 10)"
      echo ""
      echo "Environment variables:"
      echo "  RALPH_CLI       Set default CLI (overridden by --cli flag)"
      echo ""
      echo "CLI priority: --cli flag > RALPH_CLI env var > cli-config.json default > claude"
      exit 0
      ;;
    *)
      if [[ "$1" =~ ^[0-9]+$ ]]; then
        MAX_ITERATIONS="$1"
      else
        echo "Error: Unknown argument '$1'"
        echo "Usage: ./ralph.sh [--cli <name>] [max_iterations]"
        exit 1
      fi
      shift
      ;;
  esac
done

# ═══════════════════════════════════════════════════════════════════════════
# CLI Validation
# ═══════════════════════════════════════════════════════════════════════════

ACTIVE_CLI=$(get_active_cli)
validate_cli "$ACTIVE_CLI"

echo "Using CLI: $ACTIVE_CLI"

# ═══════════════════════════════════════════════════════════════════════════
# Archive Previous Run
# ═══════════════════════════════════════════════════════════════════════════

if [ -f "$PRD_FILE" ] && [ -f "$LAST_BRANCH_FILE" ]; then
  CURRENT_BRANCH=$(jq -r '.branchName // empty' "$PRD_FILE" 2>/dev/null || echo "")
  LAST_BRANCH=$(cat "$LAST_BRANCH_FILE" 2>/dev/null || echo "")

  if [ -n "$CURRENT_BRANCH" ] && [ -n "$LAST_BRANCH" ] && [ "$CURRENT_BRANCH" != "$LAST_BRANCH" ]; then
    # Archive the previous run
    DATE=$(date +%Y-%m-%d)
    # Strip "ralph/" prefix from branch name for folder
    FOLDER_NAME=$(echo "$LAST_BRANCH" | sed 's|^ralph/||')
    ARCHIVE_FOLDER="$ARCHIVE_DIR/$DATE-$FOLDER_NAME"

    echo "Archiving previous run: $LAST_BRANCH"
    mkdir -p "$ARCHIVE_FOLDER"
    [ -f "$PRD_FILE" ] && cp "$PRD_FILE" "$ARCHIVE_FOLDER/"
    [ -f "$PROGRESS_FILE" ] && cp "$PROGRESS_FILE" "$ARCHIVE_FOLDER/"
    echo "   Archived to: $ARCHIVE_FOLDER"

    # Reset progress file for new run
    echo "# Ralph Progress Log" > "$PROGRESS_FILE"
    echo "Started: $(date)" >> "$PROGRESS_FILE"
    echo "---" >> "$PROGRESS_FILE"
  fi
fi

# Track current branch
if [ -f "$PRD_FILE" ]; then
  CURRENT_BRANCH=$(jq -r '.branchName // empty' "$PRD_FILE" 2>/dev/null || echo "")
  if [ -n "$CURRENT_BRANCH" ]; then
    echo "$CURRENT_BRANCH" > "$LAST_BRANCH_FILE"
  fi
fi

# Initialize progress file if it doesn't exist
if [ ! -f "$PROGRESS_FILE" ]; then
  echo "# Ralph Progress Log" > "$PROGRESS_FILE"
  echo "Started: $(date)" >> "$PROGRESS_FILE"
  echo "---" >> "$PROGRESS_FILE"
fi

# ═══════════════════════════════════════════════════════════════════════════
# Main Loop
# ═══════════════════════════════════════════════════════════════════════════

echo "Starting Ralph - Max iterations: $MAX_ITERATIONS"

for i in $(seq 1 $MAX_ITERATIONS); do
  echo ""
  echo "═══════════════════════════════════════════════════════"
  echo "  Ralph Iteration $i of $MAX_ITERATIONS ($ACTIVE_CLI)"
  echo "═══════════════════════════════════════════════════════"

  # Build and run the CLI command
  CLI_CMD=$(build_cli_command "$ACTIVE_CLI" "$SCRIPT_DIR/prompt.md")
  OUTPUT=$(eval "$CLI_CMD" 2>&1 | tee /dev/stderr) || true

  # Check for completion signal
  if echo "$OUTPUT" | grep -q "<promise>COMPLETE</promise>"; then
    echo ""
    echo "Ralph completed all tasks!"
    echo "Completed at iteration $i of $MAX_ITERATIONS"
    exit 0
  fi

  echo "Iteration $i complete. Continuing..."
  sleep 2
done

echo ""
echo "Ralph reached max iterations ($MAX_ITERATIONS) without completing all tasks."
echo "Check $PROGRESS_FILE for status."
exit 1
