FROM mcr.microsoft.com/devcontainers/javascript-node:20

# Install system packages
RUN apt-get update && export DEBIAN_FRONTEND=noninteractive \
    && apt-get -y install --no-install-recommends \
    # Core utilities
    git \
    jq \
    bash \
    zsh \
    curl \
    wget \
    vim \
    nano \
    fzf \
    # Firewall/networking tools
    iptables \
    ipset \
    iproute2 \
    dnsutils \
    aggregate \
    # Build tools (needed for some npm packages)
    build-essential \
    python3 \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Install git-delta for enhanced diffs
RUN curl -L https://github.com/dandavison/delta/releases/download/0.16.5/git-delta_0.16.5_amd64.deb -o /tmp/delta.deb \
    && dpkg -i /tmp/delta.deb \
    && rm /tmp/delta.deb

# Configure git to use delta
RUN git config --system core.pager delta \
    && git config --system interactive.diffFilter "delta --color-only" \
    && git config --system delta.navigate true \
    && git config --system delta.side-by-side true

# Install Oh My Zsh and Powerlevel10k for node user
USER node
RUN sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended \
    && git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k

# Set zsh as default shell config
RUN echo 'ZSH_THEME="powerlevel10k/powerlevel10k"' >> ~/.zshrc \
    && echo 'POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true' >> ~/.zshrc

# Install all agentic coding CLIs globally
USER root

# Claude Code
RUN npm install -g @anthropic-ai/claude-code

# OpenAI Codex CLI
RUN npm install -g @openai/codex

# Google Gemini CLI
RUN npm install -g @google/gemini-cli

# GitHub Copilot CLI
RUN npm install -g @github/copilot

# OpenCode
RUN npm install -g opencode-ai

# Amp (Sourcegraph)
RUN npm install -g @sourcegraph/amp

# Install uv for Python package management (needed for pal-mcp-server)
RUN curl -LsSf https://astral.sh/uv/install.sh | sh
ENV PATH="/root/.local/bin:$PATH"

# Install uv for node user
USER node
RUN curl -LsSf https://astral.sh/uv/install.sh | sh
USER root
ENV PATH="/home/node/.local/bin:$PATH"

# Copy MCP setup script
COPY .devcontainer/setup-mcp.sh /usr/local/bin/setup-mcp.sh
RUN chmod +x /usr/local/bin/setup-mcp.sh

# Copy firewall initialization script
COPY .devcontainer/init-firewall.sh /usr/local/bin/init-firewall.sh
RUN chmod +x /usr/local/bin/init-firewall.sh

# Create directories for persistence
RUN mkdir -p /commandhistory \
    && touch /commandhistory/.bash_history \
    && chown -R node:node /commandhistory

# Set up bash history persistence
RUN SNIPPET="export PROMPT_COMMAND='history -a' && export HISTFILE=/commandhistory/.bash_history" \
    && echo "$SNIPPET" >> /home/node/.bashrc \
    && echo "$SNIPPET" >> /home/node/.zshrc

# Switch back to node user
USER node
WORKDIR /workspaces
