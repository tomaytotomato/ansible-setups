#!/usr/bin/env bash
set -euo pipefail

HOST=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | awk '{print $1}')
HOST_IP=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | sed 's/.*ansible_host=\([^ ]*\).*/\1/')
HOST_USER=$(grep -A 100 '^\[media_servers\]' inventory/hosts | grep -v '^#' | grep -v '^\[' | grep ansible_host | head -1 | sed 's/.*ansible_user=\([^ ]*\).*/\1/')

if [ -z "$HOST" ]; then
  echo "Error: No hosts in [media_servers] group"
  exit 1
fi

echo "Adding SSH host key for $HOST ($HOST_IP)"

ssh-keygen -R "$HOST_IP" 2>/dev/null || true
ssh-keyscan -H "$HOST_IP" >> ~/.ssh/known_hosts 2>/dev/null

if ssh -o ConnectTimeout=5 "$HOST_USER@$HOST_IP" "echo 'SSH OK'" 2>/dev/null; then
  echo "✅ SSH connection works"
else
  echo "❌ SSH connection failed"
fi
