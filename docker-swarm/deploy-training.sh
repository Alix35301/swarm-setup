#!/bin/bash

# Training Environment Deployment Script
# This script uses docker-stack.training.yml and .env.training for training deployments
# Training is treated as production and uses Docker Swarm stack deployment
# Usage: ./deploy-training.sh

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

STACK_NAME=${STACK_NAME:-gems-stack-training}
COMPOSE_FILE="$SCRIPT_DIR/docker-stack.training.yml"
ENV_FILE="$SCRIPT_DIR/.env.training"
ENV_FILE_DEST="$SCRIPT_DIR/.env"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Training Environment Deployment${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo "Stack name:        $STACK_NAME"
echo "Compose file:     $COMPOSE_FILE"
echo "Env file source:  $ENV_FILE"
echo "Env file dest:    $ENV_FILE_DEST"
echo ""

# Check if compose file exists
if [ ! -f "$COMPOSE_FILE" ]; then
    echo -e "${RED}Error: $COMPOSE_FILE not found!${NC}"
    exit 1
fi

# Check if .env.training exists
if [ ! -f "$ENV_FILE" ]; then
    echo -e "${RED}Error: $ENV_FILE not found!${NC}"
    echo "Please ensure .env.training exists in the deployment directory."
    exit 1
fi

# Copy .env.training to .env if it doesn't exist or if user wants to update
if [ ! -f "$ENV_FILE_DEST" ]; then
    echo -e "${YELLOW}Step 1: Copying .env.training to .env...${NC}"
    cp "$ENV_FILE" "$ENV_FILE_DEST"
    echo -e "${GREEN}✓ Environment file copied${NC}"
    echo ""
    echo -e "${YELLOW}Note: Please review and update $ENV_FILE_DEST with your specific values${NC}"
    echo ""
    read -p "Do you want to continue with deployment? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Deployment cancelled. You can edit $ENV_FILE_DEST and run this script again."
        exit 0
    fi
else
    echo -e "${YELLOW}Step 1: Using existing .env file...${NC}"
    echo -e "${YELLOW}Note: If you want to update from .env.training, delete .env and run this script again${NC}"
    echo ""
fi

# Validate .env file
if [ ! -f "$ENV_FILE_DEST" ]; then
    echo -e "${RED}Error: $ENV_FILE_DEST not found!${NC}"
    exit 1
fi

# Load environment variables
echo -e "${YELLOW}Step 2: Loading environment variables...${NC}"
export $(cat $ENV_FILE_DEST | grep -v '^#' | xargs)

# Deploy stack
echo ""
echo -e "${YELLOW}Step 3: Deploying training stack to Docker Swarm...${NC}"
echo ""

docker stack deploy -c $COMPOSE_FILE $STACK_NAME

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Training Stack Deployed Successfully!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "To check status:"
    echo -e "${YELLOW}  docker stack services $STACK_NAME${NC}"
    echo ""
    echo "To view logs:"
    echo -e "${YELLOW}  docker service logs -f ${STACK_NAME}_<service-name>${NC}"
    echo ""
    echo "To remove stack:"
    echo -e "${YELLOW}  docker stack rm $STACK_NAME${NC}"
else
    echo -e "${RED}Error: Deployment failed${NC}"
    exit 1
fi
