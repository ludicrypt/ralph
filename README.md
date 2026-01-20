# Ralph

![Ralph](ralph.webp)

Ralph is an autonomous AI agent loop that runs agentic coding CLIs repeatedly until all PRD items are complete. Each iteration is a fresh CLI instance with clean context. Memory persists via git history, `progress.txt`, and `prd.json`.

Based on [Geoffrey Huntley's Ralph pattern](https://ghuntley.com/ralph/).

[Read my in-depth article on how I use Ralph](https://x.com/ryancarson/status/2008548371712135632)

## Supported CLIs

Ralph supports multiple agentic coding CLIs:

| CLI | Command | Description |
|-----|---------|-------------|
| **Claude Code** (default) | `claude` | Anthropic's Claude Code CLI |
| **OpenAI Codex** | `codex` | OpenAI's Codex CLI |
| **Google Gemini** | `gemini` | Google's Gemini CLI |
| **GitHub Copilot** | `copilot` | GitHub Copilot CLI |
| **OpenCode** | `opencode` | OpenCode CLI |
| **Amp** | `amp` | Amp CLI (legacy) |

## Prerequisites

- At least one supported CLI installed and authenticated:
  - [Claude Code](https://claude.ai/code) - `npm install -g @anthropic-ai/claude-code`
  - [OpenAI Codex CLI](https://github.com/openai/codex) - `npm install -g @openai/codex`
  - [Google Gemini CLI](https://github.com/google/gemini-cli) - `npm install -g @anthropic-ai/gemini-cli`
  - [GitHub Copilot CLI](https://github.com/github/copilot-cli) - `gh extension install github/gh-copilot`
  - [OpenCode](https://github.com/opencode-ai/opencode) - See their docs
  - [Amp CLI](https://ampcode.com) - See their docs
- `jq` installed (`brew install jq` on macOS)
- A git repository for your project

## Setup

### Option 1: Dev Container (Recommended)

Run Ralph in an isolated container with all 6 CLIs pre-installed and network sandboxing:

```bash
# Build and start the dev container
devcontainer up --workspace-folder .

# Run Ralph inside the container
devcontainer exec --workspace-folder . ./ralph.sh 10

# Run with a specific CLI
devcontainer exec --workspace-folder . ./ralph.sh --cli codex 5
```

**Prerequisites:**
- Docker installed and running
- [Dev Container CLI](https://github.com/devcontainers/cli): `npm install -g @devcontainers/cli`
- API keys set as environment variables on your host:
  - `ANTHROPIC_API_KEY` (for Claude Code)
  - `OPENAI_API_KEY` (for Codex)
  - `GOOGLE_API_KEY` (for Gemini)
  - `GITHUB_TOKEN` (for Copilot)

The container includes:
- Network firewall rules that only allow connections to required API endpoints
- [PAL MCP Server](https://github.com/BeehiveInnovations/pal-mcp-server) pre-configured for all 6 CLIs (provides multi-model consensus, deep thinking, debugging, code review, and planning tools)

### Option 2: Copy to your project

Copy the ralph files into your project:

```bash
# From your project root
mkdir -p scripts/ralph
cp /path/to/ralph/ralph.sh scripts/ralph/
cp /path/to/ralph/prompt.md scripts/ralph/
chmod +x scripts/ralph/ralph.sh
```

### Option 2: Install skills globally

Copy the skills to your Amp config for use across all projects:

```bash
cp -r skills/prd ~/.config/amp/skills/
cp -r skills/ralph ~/.config/amp/skills/
```

### Configure Amp auto-handoff (recommended)

Add to `~/.config/amp/settings.json`:

```json
{
  "amp.experimental.autoHandoff": { "context": 90 }
}
```

This enables automatic handoff when context fills up, allowing Ralph to handle large stories that exceed a single context window.

## Workflow

### 1. Create a PRD

Use the PRD skill to generate a detailed requirements document:

```
Load the prd skill and create a PRD for [your feature description]
```

Answer the clarifying questions. The skill saves output to `tasks/prd-[feature-name].md`.

### 2. Convert PRD to Ralph format

Use the Ralph skill to convert the markdown PRD to JSON:

```
Load the ralph skill and convert tasks/prd-[feature-name].md to prd.json
```

This creates `prd.json` with user stories structured for autonomous execution.

### 3. Run Ralph

```bash
# Run with default CLI (Claude Code)
./scripts/ralph/ralph.sh [max_iterations]

# Run with a specific CLI
./scripts/ralph/ralph.sh --cli codex 10
./scripts/ralph/ralph.sh --cli gemini 5

# Run with CLI set via environment variable
RALPH_CLI=amp ./scripts/ralph/ralph.sh 10
```

Default is 10 iterations and Claude Code CLI.

Ralph will:
1. Create a feature branch (from PRD `branchName`)
2. Pick the highest priority story where `passes: false`
3. Implement that single story
4. Run quality checks (typecheck, tests)
5. Commit if checks pass
6. Update `prd.json` to mark story as `passes: true`
7. Append learnings to `progress.txt`
8. Repeat until all stories pass or max iterations reached

## Key Files

| File | Purpose |
|------|---------|
| `ralph.sh` | The bash loop that spawns fresh CLI instances |
| `prompt.md` | Instructions given to each CLI instance |
| `cli-config.json` | CLI configuration (commands, flags, defaults) |
| `prd.json` | User stories with `passes` status (the task list) |
| `prd.json.example` | Example PRD format for reference |
| `progress.txt` | Append-only learnings for future iterations |
| `skills/prd/` | Skill for generating PRDs |
| `skills/ralph/` | Skill for converting PRDs to JSON |
| `flowchart/` | Interactive visualization of how Ralph works |
| `.devcontainer/` | Dev container with all 6 CLIs and network sandboxing |

## Flowchart

[![Ralph Flowchart](ralph-flowchart.png)](https://snarktank.github.io/ralph/)

**[View Interactive Flowchart](https://snarktank.github.io/ralph/)** - Click through to see each step with animations.

The `flowchart/` directory contains the source code. To run locally:

```bash
cd flowchart
npm install
npm run dev
```

## CLI Configuration

### Selecting a CLI

CLI selection follows this priority order:
1. `--cli` argument: `./ralph.sh --cli codex 10`
2. `RALPH_CLI` environment variable: `RALPH_CLI=gemini ./ralph.sh`
3. Config file default: `"default": "claude"` in `cli-config.json`
4. Hardcoded fallback: `claude`

### Customizing CLI Configuration

Edit `cli-config.json` to customize CLI commands and flags:

```json
{
  "default": "claude",
  "clis": {
    "claude": {
      "command": "claude",
      "auto_approve_flags": "--dangerously-skip-permissions",
      "pipe_flag": "-p",
      "stdin_support": true
    }
  }
}
```

Each CLI entry has:
- `command`: The CLI executable name
- `auto_approve_flags`: Flags to enable autonomous operation
- `pipe_flag`: Flag(s) to accept prompt via stdin
- `stdin_support`: Whether the CLI supports stdin input

### Adding a New CLI

To add support for a new CLI, add an entry to `cli-config.json`:

```json
{
  "clis": {
    "my-cli": {
      "command": "my-cli",
      "auto_approve_flags": "--auto-approve",
      "pipe_flag": "-p",
      "stdin_support": true
    }
  }
}
```

## Critical Concepts

### Each Iteration = Fresh Context

Each iteration spawns a **new CLI instance** with clean context. The only memory between iterations is:
- Git history (commits from previous iterations)
- `progress.txt` (learnings and context)
- `prd.json` (which stories are done)

### Small Tasks

Each PRD item should be small enough to complete in one context window. If a task is too big, the LLM runs out of context before finishing and produces poor code.

Right-sized stories:
- Add a database column and migration
- Add a UI component to an existing page
- Update a server action with new logic
- Add a filter dropdown to a list

Too big (split these):
- "Build the entire dashboard"
- "Add authentication"
- "Refactor the API"

### AGENTS.md Updates Are Critical

After each iteration, Ralph updates the relevant `AGENTS.md` files with learnings. This is key because many coding CLIs automatically read these files, so future iterations (and future human developers) benefit from discovered patterns, gotchas, and conventions.

Examples of what to add to AGENTS.md:
- Patterns discovered ("this codebase uses X for Y")
- Gotchas ("do not forget to update Z when changing W")
- Useful context ("the settings panel is in component X")

### Feedback Loops

Ralph only works if there are feedback loops:
- Typecheck catches type errors
- Tests verify behavior
- CI must stay green (broken code compounds across iterations)

### Browser Verification for UI Stories

Frontend stories must include browser verification in acceptance criteria. Ralph will use available browser automation tools (e.g., dev-browser skill, puppeteer) to navigate to the page, interact with the UI, and confirm changes work.

### Stop Condition

When all stories have `passes: true`, Ralph outputs `<promise>COMPLETE</promise>` and the loop exits.

## Debugging

Check current state:

```bash
# See which stories are done
cat prd.json | jq '.userStories[] | {id, title, passes}'

# See learnings from previous iterations
cat progress.txt

# Check git history
git log --oneline -10
```

## Customizing prompt.md

Edit `prompt.md` to customize Ralph's behavior for your project:
- Add project-specific quality check commands
- Include codebase conventions
- Add common gotchas for your stack

## Archiving

Ralph automatically archives previous runs when you start a new feature (different `branchName`). Archives are saved to `archive/YYYY-MM-DD-feature-name/`.

## References

- [Geoffrey Huntley's Ralph article](https://ghuntley.com/ralph/)
- [Claude Code](https://claude.ai/code)
- [OpenAI Codex CLI](https://github.com/openai/codex)
- [Google Gemini CLI](https://github.com/google/gemini-cli)
- [GitHub Copilot CLI](https://github.com/github/gh-copilot)
- [Amp documentation](https://ampcode.com/manual)
