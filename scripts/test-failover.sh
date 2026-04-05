#!/bin/bash
set -euo pipefail

# =============================================================================
# Test failover by blocking ALB traffic
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TERRAFORM_DIR="$(dirname "$SCRIPT_DIR")/terraform"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

# Get values from Terraform output
cd "$TERRAFORM_DIR"
APP_URL=$(terraform output -raw app_url 2>/dev/null) || { echo "Run 'terraform apply' first"; exit 1; }
ALB_URL=$(terraform output -raw aws_alb_url 2>/dev/null)
GCP_URL=$(terraform output -raw gcp_cloud_run_url 2>/dev/null)
ALB_SG_ID=$(terraform output -raw alb_security_group_id 2>/dev/null)

echo "============================================"
echo " Multi-Cloud Failover Test"
echo "============================================"
echo ""
echo "  App URL:     ${APP_URL}"
echo "  AWS (ALB):   ${ALB_URL}"
echo "  GCP (Run):   ${GCP_URL}"
echo "  ALB SG ID:   ${ALB_SG_ID}"
echo ""

# =============================================================================
# Phase 1: Verify normal operation
# =============================================================================
log "Phase 1: Verifying normal operation..."
echo ""

log "Direct AWS response:"
curl -s "${ALB_URL}/" | python3 -m json.tool 2>/dev/null || curl -s "${ALB_URL}/"
echo ""

log "Direct GCP response:"
curl -s "${GCP_URL}/" | python3 -m json.tool 2>/dev/null || curl -s "${GCP_URL}/"
echo ""

log "Failover DNS response (should be AWS):"
curl -s "${APP_URL}/" | python3 -m json.tool 2>/dev/null || curl -s "${APP_URL}/"
echo ""

# =============================================================================
# Phase 2: Simulate AWS failure
# =============================================================================
read -p "$(echo -e ${YELLOW}Press Enter to simulate AWS failure by blocking ALB traffic...${NC})" _

log "Revoking ALB security group ingress rule..."
aws ec2 revoke-security-group-ingress \
  --group-id "${ALB_SG_ID}" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0

warn "ALB traffic blocked! Route 53 health check will fail in ~90 seconds."
warn "Waiting for DNS failover (checking every 10 seconds)..."
echo ""

# Poll until we see GCP response
for i in $(seq 1 30); do
  RESPONSE=$(curl -s "${APP_URL}/" 2>/dev/null || echo '{"cloud":"error"}')
  CLOUD=$(echo "$RESPONSE" | python3 -c "import sys,json; print(json.load(sys.stdin).get('cloud','error'))" 2>/dev/null || echo "error")
  TIMESTAMP=$(date '+%H:%M:%S')

  if [ "$CLOUD" = "gcp" ]; then
    echo -e "  ${TIMESTAMP}: ${GREEN}cloud=${CLOUD} - FAILOVER SUCCESSFUL!${NC}"
    break
  elif [ "$CLOUD" = "aws" ]; then
    echo -e "  ${TIMESTAMP}: ${CYAN}cloud=${CLOUD} - Still on AWS (waiting for failover)${NC}"
  else
    echo -e "  ${TIMESTAMP}: ${YELLOW}cloud=${CLOUD} - DNS transitioning...${NC}"
  fi
  sleep 10
done

echo ""

# =============================================================================
# Phase 3: Restore AWS
# =============================================================================
read -p "$(echo -e ${YELLOW}Press Enter to restore AWS ALB traffic...${NC})" _

log "Restoring ALB security group ingress rule..."
aws ec2 authorize-security-group-ingress \
  --group-id "${ALB_SG_ID}" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0

log "ALB traffic restored! Waiting for DNS to switch back to AWS..."
echo ""

for i in $(seq 1 30); do
  RESPONSE=$(curl -s "${APP_URL}/" 2>/dev/null || echo '{"cloud":"error"}')
  CLOUD=$(echo "$RESPONSE" | python3 -c "import sys,json; print(json.load(sys.stdin).get('cloud','error'))" 2>/dev/null || echo "error")
  TIMESTAMP=$(date '+%H:%M:%S')

  if [ "$CLOUD" = "aws" ]; then
    echo -e "  ${TIMESTAMP}: ${GREEN}cloud=${CLOUD} - FAILBACK SUCCESSFUL!${NC}"
    break
  else
    echo -e "  ${TIMESTAMP}: ${CYAN}cloud=${CLOUD} - Still on GCP (waiting for failback)${NC}"
  fi
  sleep 10
done

echo ""
log "Failover test complete!"
