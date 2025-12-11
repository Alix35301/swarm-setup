#!/bin/bash

# Full Deployment Script: Build, Push, and Deploy
# Usage: ./full-deploy.sh <service-name> [tag] [dockerfile] [manager-ip]
# Example: ./full-deploy.sh gems-workspace-web latest docker/training/Dockerfile 10.242.254.25

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Check if service name is provided
if [ -z "$1" ]; then
    echo -e "${RED}Error: Service name is required${NC}"
    echo "Usage: $0 <service-name> [tag] [dockerfile] [manager-ip]"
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
    echo "  $0 gems-workspace-web latest docker/training/Dockerfile 10.242.254.25"
    exit 1
fi

SERVICE_NAME=$1
TAG=${2:-latest}
DOCKERFILE=${3:-docker/training/Dockerfile}
MANAGER_IP=${4:-10.242.254.25}

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Full Deployment Pipeline${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo "Service:     $SERVICE_NAME"
echo "Tag:         $TAG"
echo "Dockerfile:  $DOCKERFILE"
echo "Manager IP:  $MANAGER_IP"
echo ""

# Step 1: Build and Push
echo -e "${YELLOW}Step 1: Building and pushing image...${NC}"
echo ""

"$SCRIPT_DIR/build-and-push.sh" "$SERVICE_NAME" "$TAG" "$DOCKERFILE"

if [ $? -ne 0 ]; then
    echo -e "${RED}Error: Build and push failed${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}✓ Build and push completed${NC}"
echo ""

# Ask if user wants to deploy
read -p "Do you want to deploy to Docker Swarm now? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo ""
    echo "Skipping deployment. You can deploy later using:"
    echo -e "${YELLOW}  ./deploy-to-swarm.sh $SERVICE_NAME $TAG $MANAGER_IP${NC}"
    exit 0
fi

# Step 2: Deploy to Swarm
echo ""
echo -e "${YELLOW}Step 2: Deploying to Docker Swarm...${NC}"
echo ""

"$SCRIPT_DIR/deploy-to-swarm.sh" "$SERVICE_NAME" "$TAG" "$MANAGER_IP"

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Full Deployment Complete!${NC}"
    echo -e "${GREEN}========================================${NC}"
else
    echo -e "${RED}Error: Deployment failed${NC}"
    exit 1
fi
