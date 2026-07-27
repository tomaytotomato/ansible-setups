#!/usr/bin/env bash
set -euo pipefail

echo "====================================="
echo "Media Server Ansible - Dry Run Test"
echo "====================================="
echo ""

# Step 1: Bootstrap if needed
if [ ! -d "$HOME/.venvs/ansible" ]; then
  echo "Step 1: Setting up Ansible environment..."
  ./pre-setup.sh
  echo ""
else
  echo "Step 1: Ansible venv already exists ✓"
  echo ""
fi

# Step 2: Activate venv
echo "Step 2: Activating Ansible venv..."
source "$HOME/.venvs/ansible/bin/activate"
echo "Ansible version: $(ansible-playbook --version | head -1)"
echo ""

# Step 2.5: Check required collections
echo "Step 2.5: Verifying required collections..."
if ! ansible-galaxy collection list | grep -q "community.docker"; then
  echo "Installing collections..."
  ansible-galaxy install -r requirements.yml
  echo "✓ Installed"
fi
echo "✓ All requirements present"
echo ""

# Step 3: Check inventory
echo "Step 3: Checking inventory configuration..."
echo ""
echo "Media servers configured:"
grep -A 5 "^\[media_servers\]" inventory/hosts || echo "  No media_servers group found!"
echo ""

# Step 4: Syntax check
echo "Step 4: Running syntax check..."
ansible-playbook media-server.yml --syntax-check
echo "✓ Syntax is valid"
echo ""

# Step 5: List tasks
echo "Step 5: Tasks that would run..."
ansible-playbook media-server.yml --list-tasks | head -30
echo ""

# Step 6: Dry run
echo "Step 6: Running dry run (--check --diff)..."
echo "This will show what WOULD change without making actual changes"
echo ""
read -p "Press ENTER to continue with dry run, or Ctrl+C to abort..."
echo ""

ansible-playbook media-server.yml --check --diff

echo ""
echo "====================================="
echo "Dry run complete!"
echo "====================================="
echo ""
echo "To actually run the playbook:"
echo "  make media-run"
echo ""
