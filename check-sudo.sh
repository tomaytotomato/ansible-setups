#!/usr/bin/env bash
set -euo pipefail

# Get first host from media_servers group
HOST=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | awk '{print $1}')
HOST_IP=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | sed 's/.*ansible_host=\([^ ]*\).*/\1/')
HOST_USER=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | sed 's/.*ansible_user=\([^ ]*\).*/\1/')

if [ -z "$HOST" ]; then
  echo "Error: No hosts configured in [media_servers] group"
  echo "Edit inventory/hosts first"
  exit 1
fi

echo "Checking sudo configuration..."
echo "Host: $HOST ($HOST_IP)"
echo "User: $HOST_USER"
echo ""

if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 "$HOST_USER@$HOST_IP" "sudo -n true" 2>/dev/null; then
  echo "✅ Passwordless sudo already configured"
else
  echo "⚠️  Password required for sudo"
  echo ""
  echo "Solutions:"
  echo "  1. ./setup-passwordless-sudo.sh"
  echo "  2. Use ansible-vault (see SUDO_PASSWORD_GUIDE.md)"
fi
