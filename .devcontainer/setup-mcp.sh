#!/bin/bash
# MCP Server Configuration Script for Ralph Dev Container
# Configures pal-mcp-server for all 6 agentic coding CLIs

set -e

echo "Setting up MCP server configurations for all CLIs..."

# Common environment variables for pal-mcp-server
PAL_ENV='{"DISABLED_TOOLS": "analyze,refactor,testgen,secaudit,docgen,tracer", "DEFAULT_MODEL": "auto"}'
PAL_COMMAND="uvx"
PAL_ARGS='["--from", "git+https://github.com/BeehiveInnovations/pal-mcp-server.git", "pal-mcp-server"]'

# 1. Claude Code: ~/.claude/settings.json
echo "Configuring Claude Code..."
mkdir -p ~/.claude
if [ -f ~/.claude/settings.json ]; then
    # Merge with existing settings
    jq --argjson env "$PAL_ENV" --argjson args "$PAL_ARGS" --arg cmd "$PAL_COMMAND" '
        .mcpServers.pal = {
            "command": $cmd,
            "args": $args,
            "env": $env
        }
    ' ~/.claude/settings.json > ~/.claude/settings.json.tmp && mv ~/.claude/settings.json.tmp ~/.claude/settings.json
else
    cat > ~/.claude/settings.json << 'EOF'
{
  "mcpServers": {
    "pal": {
      "command": "uvx",
      "args": ["--from", "git+https://github.com/BeehiveInnovations/pal-mcp-server.git", "pal-mcp-server"],
      "env": {
        "DISABLED_TOOLS": "analyze,refactor,testgen,secaudit,docgen,tracer",
        "DEFAULT_MODEL": "auto"
      }
    }
  }
}
EOF
fi

# 2. Codex: ~/.codex/config.toml (TOML format)
echo "Configuring Codex..."
mkdir -p ~/.codex
cat > ~/.codex/config.toml << 'EOF'
# MCP Server Configuration for Codex

[mcp_servers.pal]
command = "uvx"
args = ["--from", "git+https://github.com/BeehiveInnovations/pal-mcp-server.git", "pal-mcp-server"]

[mcp_servers.pal.env]
DISABLED_TOOLS = "analyze,refactor,testgen,secaudit,docgen,tracer"
DEFAULT_MODEL = "auto"
EOF

# 3. Gemini CLI: ~/.gemini/settings.json
echo "Configuring Gemini CLI..."
mkdir -p ~/.gemini
cat > ~/.gemini/settings.json << 'EOF'
{
  "mcpServers": {
    "pal": {
      "command": "uvx",
      "args": ["--from", "git+https://github.com/BeehiveInnovations/pal-mcp-server.git", "pal-mcp-server"],
      "env": {
        "DISABLED_TOOLS": "analyze,refactor,testgen,secaudit,docgen,tracer",
        "DEFAULT_MODEL": "auto"
      }
    }
  }
}
EOF

# 4. Copilot: ~/.copilot/mcp-config.json
echo "Configuring GitHub Copilot..."
mkdir -p ~/.copilot
cat > ~/.copilot/mcp-config.json << 'EOF'
{
  "mcpServers": {
    "pal": {
      "command": "uvx",
      "args": ["--from", "git+https://github.com/BeehiveInnovations/pal-mcp-server.git", "pal-mcp-server"],
      "env": {
        "DISABLED_TOOLS": "analyze,refactor,testgen,secaudit,docgen,tracer",
        "DEFAULT_MODEL": "auto"
      }
    }
  }
}
EOF

# 5. OpenCode: ~/.config/opencode/config.json
echo "Configuring OpenCode..."
mkdir -p ~/.config/opencode
cat > ~/.config/opencode/config.json << 'EOF'
{
  "mcpServers": {
    "pal": {
      "command": "uvx",
      "args": ["--from", "git+https://github.com/BeehiveInnovations/pal-mcp-server.git", "pal-mcp-server"],
      "env": {
        "DISABLED_TOOLS": "analyze,refactor,testgen,secaudit,docgen,tracer",
        "DEFAULT_MODEL": "auto"
      }
    }
  }
}
EOF

# 6. Amp: ~/.config/amp/mcp-servers.json
echo "Configuring Amp..."
mkdir -p ~/.config/amp
cat > ~/.config/amp/mcp-servers.json << 'EOF'
{
  "mcpServers": {
    "pal": {
      "command": "uvx",
      "args": ["--from", "git+https://github.com/BeehiveInnovations/pal-mcp-server.git", "pal-mcp-server"],
      "env": {
        "DISABLED_TOOLS": "analyze,refactor,testgen,secaudit,docgen,tracer",
        "DEFAULT_MODEL": "auto"
      }
    }
  }
}
EOF

echo ""
echo "MCP server configurations created for all CLIs:"
echo "  - Claude Code: ~/.claude/settings.json"
echo "  - Codex: ~/.codex/config.toml"
echo "  - Gemini CLI: ~/.gemini/settings.json"
echo "  - Copilot: ~/.copilot/mcp-config.json"
echo "  - OpenCode: ~/.config/opencode/config.json"
echo "  - Amp: ~/.config/amp/mcp-servers.json"
echo ""
echo "PAL MCP Server will be available to all CLIs."
