# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

> Think carefully and implement the most concise solution that changes as little code as possible.

## Project Overview

This is a No-IP IPv6 DDNS automatic update script project written in Bash. The system monitors public IPv6 address changes every 5 minutes and automatically updates No-IP DNS records when changes are detected.

## Core Architecture

### Script Components
- **`noip-ipv6-ddns.sh`** - Main script that handles IPv6 detection and DDNS updates
- **`noip-ddns-monitor.sh`** - Monitoring wrapper that runs the main script every 5 minutes
- **`noip-ddns.conf`** - Configuration file with credentials and settings (separate from scripts)
- **`noip-ddns.service`** - Systemd service configuration for automatic startup

### Key Design Patterns
- **Smart Update Logic**: Only updates No-IP when IPv6 address actually changes (uses `last_ipv6.txt` cache)
- **Fallback IPv6 Detection**: Multiple methods for getting public IPv6 (external services → local interface)
- **Comprehensive Error Handling**: Handles all No-IP API responses with proper logging
- **Security**: Credentials stored in separate config file, HTTPS-only API calls

## Common Development Tasks

### Testing Scripts
```bash
# Test main script directly (one-time check)
./noip-ipv6-ddns.sh

# Test monitoring mode
./noip-ddns-monitor.sh

# Check logs
tail -f noip-ddns.log
```

### Service Management
```bash
# Install as system service
sudo cp noip-ddns.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable noip-ddns
sudo systemctl start noip-ddns

# Check service status
sudo systemctl status noip-ddns
sudo journalctl -u noip-ddns -f
```

### Configuration Setup
```bash
# Create configuration from template
cp noip-ddns.conf.example noip-ddns.conf
# Edit with actual No-IP credentials
```

## Configuration Structure

The system requires three essential config variables:
- `NOIP_USERNAME` - No-IP account username
- `NOIP_PASSWORD` - No-IP password or DDNS key
- `NOIP_HOSTNAME` - Domain to update (e.g., "myserver.ddns.net")

Optional settings include `LOG_LEVEL`, `TIMEOUT`, and `RETRY_COUNT`.

## IPv6 Detection Logic

The script uses a hierarchical approach for IPv6 detection:
1. **External Service**: `https://v6.ident.me` (primary)
2. **Backup External**: `https://ifconfig.co/ip`
3. **Local Interface**: Direct network interface parsing (fallback)

Filters out link-local (`fe80:`) and unique local (`fc00:`/`fd00:`) addresses to ensure only public IPv6 addresses are used.

## No-IP API Response Handling

The system handles all standard No-IP API responses:
- `good hostname` - Success
- `nochg hostname` - No change needed
- `nohost`, `badauth`, `badagent`, `donator`, `!abuse`, `911` - Various error conditions

## Code Style

- Use Chinese comments for user-facing text (README, error messages)
- Maintain consistent logging format: `[YYYY-MM-DD HH:MM:SS] message`
- Follow existing Bash patterns: parameter validation, error handling, function structure
- Keep security-sensitive data in separate config files
