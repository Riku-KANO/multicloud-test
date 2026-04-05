#!/bin/bash
set -euo pipefail

# =============================================================================
# Build and push Docker image to both ECR and Artifact Registry
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
APP_DIR="${PROJECT_ROOT}/app"
IMAGE_NAME="multicloud-app"
TAG="${1:-latest}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# Get AWS account ID and region
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text) || error "AWS CLI not configured"
AWS_REGION=$(aws configure get region || echo "ap-northeast-1")

# Get GCP project ID and region
GCP_PROJECT_ID=$(gcloud config get-value project 2>/dev/null) || error "gcloud CLI not configured"
GCP_REGION="asia-northeast2"

ECR_REPO="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/multicloud"
GAR_REPO="${GCP_REGION}-docker.pkg.dev/${GCP_PROJECT_ID}/multicloud/app"

# =============================================================================
# Build
# =============================================================================
log "Building Docker image..."
docker build -t "${IMAGE_NAME}:${TAG}" "${APP_DIR}"

# =============================================================================
# Push to AWS ECR
# =============================================================================
log "Logging in to ECR..."
aws ecr get-login-password --region "${AWS_REGION}" | \
  docker login --username AWS --password-stdin "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

log "Tagging and pushing to ECR..."
docker tag "${IMAGE_NAME}:${TAG}" "${ECR_REPO}:${TAG}"
docker push "${ECR_REPO}:${TAG}"

# =============================================================================
# Push to GCP Artifact Registry
# =============================================================================
log "Logging in to Artifact Registry..."
gcloud auth configure-docker "${GCP_REGION}-docker.pkg.dev" --quiet

log "Tagging and pushing to Artifact Registry..."
docker tag "${IMAGE_NAME}:${TAG}" "${GAR_REPO}:${TAG}"
docker push "${GAR_REPO}:${TAG}"

# =============================================================================
# Summary
# =============================================================================
echo ""
log "Images pushed successfully!"
echo "  ECR: ${ECR_REPO}:${TAG}"
echo "  GAR: ${GAR_REPO}:${TAG}"
echo ""
log "Update terraform.tfvars with these image URIs:"
echo "  aws_container_image = \"${ECR_REPO}:${TAG}\""
echo "  gcp_container_image = \"${GAR_REPO}:${TAG}\""
