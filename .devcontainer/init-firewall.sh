#!/bin/bash
# Network sandboxing script for Ralph devcontainer
# Whitelists required API domains and blocks all other outbound traffic

set -e

echo "Initializing network firewall for Ralph devcontainer..."

# Allowed domains for all supported CLIs
ALLOWED_DOMAINS=(
    # Anthropic (Claude Code, Amp)
    "api.anthropic.com"
    "statsig.anthropic.com"
    "sentry.io"

    # OpenAI (Codex)
    "api.openai.com"

    # Google (Gemini)
    "generativelanguage.googleapis.com"
    "oauth2.googleapis.com"

    # GitHub (Copilot, gh CLI)
    "api.github.com"
    "github.com"
    "copilot-proxy.githubusercontent.com"
    "objects.githubusercontent.com"

    # Amp (Sourcegraph)
    "ampcode.com"
    "sourcegraph.com"
    "api.ampcode.com"

    # Package registries (for CLI updates)
    "registry.npmjs.org"
    "npmjs.org"

    # Python packages (for pal-mcp-server via uvx)
    "pypi.org"
    "files.pythonhosted.org"
    "astral.sh"

    # DNS
    "dns.google"
)

# Flush existing rules (preserve Docker rules)
iptables -F OUTPUT 2>/dev/null || true

# Allow loopback
iptables -A OUTPUT -o lo -j ACCEPT

# Allow established connections
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Allow DNS (UDP and TCP port 53)
iptables -A OUTPUT -p udp --dport 53 -j ACCEPT
iptables -A OUTPUT -p tcp --dport 53 -j ACCEPT

# Allow connections to Docker network (host access)
iptables -A OUTPUT -d 172.16.0.0/12 -j ACCEPT
iptables -A OUTPUT -d 192.168.0.0/16 -j ACCEPT
iptables -A OUTPUT -d 10.0.0.0/8 -j ACCEPT

# Resolve and allow each whitelisted domain
for domain in "${ALLOWED_DOMAINS[@]}"; do
    echo "Allowing: $domain"

    # Resolve domain to IPs (may return multiple)
    ips=$(dig +short "$domain" A 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' || true)

    for ip in $ips; do
        iptables -A OUTPUT -d "$ip" -p tcp --dport 443 -j ACCEPT
        iptables -A OUTPUT -d "$ip" -p tcp --dport 80 -j ACCEPT
    done

    # Also try to resolve CNAME chains
    cnames=$(dig +short "$domain" CNAME 2>/dev/null || true)
    for cname in $cnames; do
        cname_ips=$(dig +short "$cname" A 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' || true)
        for ip in $cname_ips; do
            iptables -A OUTPUT -d "$ip" -p tcp --dport 443 -j ACCEPT
            iptables -A OUTPUT -d "$ip" -p tcp --dport 80 -j ACCEPT
        done
    done
done

# Allow HTTPS to common CDNs that APIs might use
# (These IPs change frequently, so we allow the ranges)
echo "Allowing common CDN ranges..."

# Cloudflare ranges (used by many services)
for range in 103.21.244.0/22 103.22.200.0/22 103.31.4.0/22 104.16.0.0/13 104.24.0.0/14 108.162.192.0/18 131.0.72.0/22 141.101.64.0/18 162.158.0.0/15 172.64.0.0/13 173.245.48.0/20 188.114.96.0/20 190.93.240.0/20 197.234.240.0/22 198.41.128.0/17; do
    iptables -A OUTPUT -d "$range" -p tcp --dport 443 -j ACCEPT
done

# AWS ranges for common API endpoints (limited)
for range in 54.230.0.0/16 52.84.0.0/15 99.84.0.0/16 143.204.0.0/16; do
    iptables -A OUTPUT -d "$range" -p tcp --dport 443 -j ACCEPT
done

# Google Cloud ranges (for Gemini)
for range in 34.64.0.0/10 35.184.0.0/13 35.192.0.0/14 35.196.0.0/15 35.198.0.0/16 35.199.0.0/17; do
    iptables -A OUTPUT -d "$range" -p tcp --dport 443 -j ACCEPT
done

# Default policy: log and drop all other outbound traffic
iptables -A OUTPUT -j LOG --log-prefix "RALPH-BLOCKED: " --log-level 4
iptables -A OUTPUT -j DROP

echo "Firewall initialized. Allowed domains:"
printf '  - %s\n' "${ALLOWED_DOMAINS[@]}"
echo ""
echo "All other outbound traffic is blocked."
echo "Check /var/log/syslog for blocked connection attempts (RALPH-BLOCKED prefix)."
