#!/bin/bash
set -euo pipefail

# =============================================================================
# Destroy all cloud resources
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TERRAFORM_DIR="$(dirname "$SCRIPT_DIR")/terraform"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}WARNING: This will destroy all cloud resources created by Terraform.${NC}"
echo ""
read -p "Are you sure? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
  echo "Aborted."
  exit 0
fi

cd "$TERRAFORM_DIR"

echo -e "${GREEN}[INFO]${NC} Running terraform destroy..."
terraform destroy -auto-approve

echo ""
echo -e "${GREEN}[INFO]${NC} All resources destroyed."
echo -e "${YELLOW}[NOTE]${NC} Domain registration (if done via Route 53) is NOT affected by terraform destroy."
echo -e "${YELLOW}[NOTE]${NC} Delete ECR/Artifact Registry images manually if needed."
