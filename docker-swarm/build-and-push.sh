#!/bin/bash

# Manual Build and Push Script for Docker Images
# Usage: ./build-and-push.sh <service-name> [tag] [dockerfile]
# Example: ./build-and-push.sh gems-workspace-web latest docker/training/Dockerfile

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
REGISTRY="git.egov.mv"
GROUP="ncit_new"
PROJECT_PATH="gems-workspace"
GITLAB_HOST_IP="10.242.3.21"

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Check if service name is provided
if [ -z "$1" ]; then
    echo -e "${RED}Error: Service name is required${NC}"
    echo "Usage: $0 <service-name> [tag] [dockerfile]"
    echo ""
    echo "Available services:"
    echo "  - gems-workspace-web"
    echo "  - gems-api"
    echo "  - calendar-api"
    echo "  - notifications"
    echo "  - opal"
    echo "  - jade"
    echo "  - topaz"
    echo "  - citrine"
    echo ""
    echo "Examples:"
    echo "  $0 gems-workspace-web"
    echo "  $0 gems-workspace-web v1.0.0"
    echo "  $0 gems-workspace-web latest docker/training/Dockerfile"
    exit 1
fi

SERVICE_NAME=$1
TAG=${2:-latest}
DOCKERFILE=${3:-docker/training/Dockerfile}

# Service directory
SERVICE_DIR="$WORKSPACE_ROOT/$SERVICE_NAME"

# Check if service directory exists
if [ ! -d "$SERVICE_DIR" ]; then
    echo -e "${RED}Error: Service directory not found: $SERVICE_DIR${NC}"
    exit 1
fi

# Check if Dockerfile exists
if [ ! -f "$SERVICE_DIR/$DOCKERFILE" ]; then
    echo -e "${RED}Error: Dockerfile not found: $SERVICE_DIR/$DOCKERFILE${NC}"
    exit 1
fi

# Image name
IMAGE_NAME="$REGISTRY/$GROUP/$PROJECT_PATH/$SERVICE_NAME"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Building and Pushing Docker Image${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Service:     $SERVICE_NAME"
echo "Tag:         $TAG"
echo "Dockerfile:  $DOCKERFILE"
echo "Image:       $IMAGE_NAME:$TAG"
echo ""

# Read deploy token from file
DEPLOY_TOKEN_FILE="$WORKSPACE_ROOT/deployment/deploy_token"
if [ -f "$DEPLOY_TOKEN_FILE" ]; then
    # Read deploy token (training token is on line 2)
    DEPLOY_TOKEN=$(sed -n '2p' "$DEPLOY_TOKEN_FILE" | tr -d '[:space:]')
    DEPLOY_USER=$(sed -n '3p' "$DEPLOY_TOKEN_FILE" | tr -d '[:space:]')
else
    echo -e "${YELLOW}Warning: deploy_token file not found. You'll need to login manually.${NC}"
    DEPLOY_TOKEN=""
    DEPLOY_USER=""
fi

# Login to registry
echo -e "${YELLOW}Step 1: Logging in to registry...${NC}"
if [ -n "$DEPLOY_TOKEN" ] && [ -n "$DEPLOY_USER" ]; then
    echo "$DEPLOY_TOKEN" | docker login "$REGISTRY" -u "$DEPLOY_USER" --password-stdin
else
    echo "Please login manually:"
    docker login "$REGISTRY"
fi

if [ $? -ne 0 ]; then
    echo -e "${RED}Error: Failed to login to registry${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Logged in successfully${NC}"
echo ""

# Build image
echo -e "${YELLOW}Step 2: Building image...${NC}"
cd "$SERVICE_DIR"

docker build \
  -f "$DOCKERFILE" \
  -t "$IMAGE_NAME:$TAG" \
  -t "$IMAGE_NAME:latest" \
  --add-host "git.egov.mv:$GITLAB_HOST_IP" \
  .

if [ $? -ne 0 ]; then
    echo -e "${RED}Error: Build failed${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Image built successfully${NC}"
echo ""

# Push image
echo -e "${YELLOW}Step 3: Pushing image to registry...${NC}"

# Push version tag
echo "Pushing $IMAGE_NAME:$TAG..."
docker push "$IMAGE_NAME:$TAG"

if [ $? -ne 0 ]; then
    echo -e "${RED}Error: Failed to push $IMAGE_NAME:$TAG${NC}"
    exit 1
fi

# Push latest tag (if not already latest)
if [ "$TAG" != "latest" ]; then
    echo "Pushing $IMAGE_NAME:latest..."
    docker push "$IMAGE_NAME:latest"
    
    if [ $? -ne 0 ]; then
        echo -e "${YELLOW}Warning: Failed to push latest tag${NC}"
    fi
fi

echo -e "${GREEN}✓ Image pushed successfully${NC}"
echo ""

# Summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Build and Push Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Image: $IMAGE_NAME:$TAG"
echo ""
echo "To deploy to Docker Swarm, run on manager node:"
echo -e "${YELLOW}  docker service update --image $IMAGE_NAME:$TAG gems-stack_$SERVICE_NAME${NC}"
echo ""
echo "Or update .env file in deployment/docker-swarm/ and run:"
echo -e "${YELLOW}  REGISTRY=$REGISTRY/$GROUP/$PROJECT_PATH/ TAG=$TAG ./deploy.sh${NC}"
echo ""
