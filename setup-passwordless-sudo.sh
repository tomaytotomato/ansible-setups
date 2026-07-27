#!/usr/bin/env bash
set -euo pipefail

HOST=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | awk '{print $1}')
HOST_IP=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | sed 's/.*ansible_host=\([^ ]*\).*/\1/')
HOST_USER=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | sed 's/.*ansible_user=\([^ ]*\).*/\1/')

if [ -z "$HOST" ]; then
  echo "Error: No hosts in [media_servers] group"
  exit 1
fi

echo "Configuring passwordless sudo for $HOST_USER on $HOST"
echo ""
read -p "Press ENTER to continue or Ctrl+C to abort..."

ssh -t "$HOST_USER@$HOST_IP" "echo '$HOST_USER ALL=(ALL) NOPASSWD:ALL' | sudo tee /etc/sudoers.d/$HOST_USER > /dev/null && sudo chmod 0440 /etc/sudoers.d/$HOST_USER"

if ssh "$HOST_USER@$HOST_IP" "sudo -n true" 2>/dev/null; then
  echo ""
  echo "✅ Passwordless sudo configured"
  echo ""
  echo "Remove -K flags:"
  echo "  sed -i 's/ -K//g' Makefile test-dry-run.sh"
else
  echo "❌ Failed"
fi
