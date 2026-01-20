# Ralph Agent Instructions

## Overview

Ralph is an autonomous AI agent loop that runs agentic coding CLIs repeatedly until all PRD items are complete. Each iteration is a fresh CLI instance with clean context.

## Commands

```bash
# Run the flowchart dev server
cd flowchart && npm run dev

# Build the flowchart
cd flowchart && npm run build

# Run Ralph with default CLI (Claude Code)
./ralph.sh [max_iterations]

# Run Ralph with a specific CLI
./ralph.sh --cli codex 10
./ralph.sh --cli gemini 5
./ralph.sh --cli amp 10

# Run with CLI via environment variable
RALPH_CLI=amp ./ralph.sh 10

# Dev Container commands
devcontainer build --workspace-folder .
devcontainer up --workspace-folder .
devcontainer exec --workspace-folder . ./ralph.sh 10
devcontainer exec --workspace-folder . ./ralph.sh --cli codex 5
```

## Key Files

- `ralph.sh` - The bash loop that spawns fresh CLI instances
- `prompt.md` - Instructions given to each CLI instance
- `cli-config.json` - CLI configuration (commands, flags, defaults)
- `prd.json.example` - Example PRD format
- `flowchart/` - Interactive React Flow diagram explaining how Ralph works
- `.devcontainer/` - Dev container configuration with all 6 CLIs pre-installed

## CLI Support

Ralph supports multiple agentic coding CLIs. The default is Claude Code.

**Supported CLIs:** claude (default), codex, gemini, copilot, opencode, amp

**Selection priority:**
1. `--cli` argument
2. `RALPH_CLI` environment variable
3. `cli-config.json` default
4. Fallback to `claude`

To add a new CLI, edit `cli-config.json`.

## Flowchart

The `flowchart/` directory contains an interactive visualization built with React Flow. It's designed for presentations - click through to reveal each step with animations.

To run locally:
```bash
cd flowchart
npm install
npm run dev
```

## Dev Container

The `.devcontainer/` directory provides an isolated environment with all 6 CLIs pre-installed and network sandboxing enabled.

**Included CLIs:** Claude Code, Codex, Gemini, Copilot, OpenCode, Amp

**API keys:** Set these environment variables on your host before starting:
- `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GOOGLE_API_KEY`, `GITHUB_TOKEN`

**Network firewall:** Only allows connections to required API endpoints (Anthropic, OpenAI, Google, GitHub, Sourcegraph, npm registry, PyPI).

## PAL MCP Server

The dev container includes [pal-mcp-server](https://github.com/BeehiveInnovations/pal-mcp-server) configured for all 6 CLIs. PAL provides multi-model consensus, deep thinking, debugging, code review, and planning tools.

**Configuration locations:**
- Claude Code: `~/.claude/settings.json`
- Codex: `~/.codex/config.toml`
- Gemini CLI: `~/.gemini/settings.json`
- Copilot: `~/.copilot/mcp-config.json`
- OpenCode: `~/.config/opencode/config.json`
- Amp: `~/.config/amp/mcp-servers.json`

**Project-level config:** `.mcp.json` at repository root (for CLIs that support it)

**Disabled tools:** analyze, refactor, testgen, secaudit, docgen, tracer (to avoid conflicts with CLI built-in capabilities)

## Patterns

- Each iteration spawns a fresh CLI instance with clean context
- Memory persists via git history, `progress.txt`, and `prd.json`
- Stories should be small enough to complete in one context window
- Always update AGENTS.md with discovered patterns for future iterations
- CLI selection is configurable via `--cli` flag, `RALPH_CLI` env var, or `cli-config.json`
