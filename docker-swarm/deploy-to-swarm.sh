#!/bin/bash

# Deploy to Docker Swarm Script
# Usage: ./deploy-to-swarm.sh <service-name> [tag] [manager-ip]
# Example: ./deploy-to-swarm.sh gems-workspace-web latest 10.242.254.25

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
STACK_NAME="gems-stack"
DEFAULT_MANAGER_IP="10.242.254.25"

# Check if service name is provided
if [ -z "$1" ]; then
    echo -e "${RED}Error: Service name is required${NC}"
    echo "Usage: $0 <service-name> [tag] [manager-ip]"
    echo ""
    echo "Examples:"
    echo "  $0 gems-workspace-web"
    echo "  $0 gems-workspace-web latest"
    echo "  $0 gems-workspace-web v1.0.0 10.242.254.25"
    exit 1
fi

SERVICE_NAME=$1
TAG=${2:-latest}
MANAGER_IP=${3:-$DEFAULT_MANAGER_IP}

# Image name
IMAGE_NAME="$REGISTRY/$GROUP/$PROJECT_PATH/$SERVICE_NAME:$TAG"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deploying to Docker Swarm${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Service:     $SERVICE_NAME"
echo "Image:       $IMAGE_NAME"
echo "Manager IP:  $MANAGER_IP"
echo "Stack:       $STACK_NAME"
echo ""

# Check if we can SSH to manager
echo -e "${YELLOW}Step 1: Checking SSH connection to manager...${NC}"
if ! ssh -o ConnectTimeout=5 -o BatchMode=yes "user@$MANAGER_IP" exit 2>/dev/null; then
    echo -e "${YELLOW}SSH connection test failed. You may need to enter password.${NC}"
    echo "Please ensure you can SSH to $MANAGER_IP"
    read -p "Continue? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Deploy to swarm
echo -e "${YELLOW}Step 2: Updating service in Docker Swarm...${NC}"
echo ""

ssh "ubuntu@$MANAGER_IP" << EOF
    SERVICE_FULL_NAME="${STACK_NAME}_${SERVICE_NAME}"
    echo "Checking if service exists: \$SERVICE_FULL_NAME"
    echo ""
    
    # Check if service exists
    if ! docker service ls | grep -q "\$SERVICE_FULL_NAME"; then
        echo "Error: Service \$SERVICE_FULL_NAME not found!"
        echo ""
        echo "Available stacks:"
        docker stack ls
        echo ""
        echo "Available services:"
        docker service ls
        echo ""
        echo "Possible solutions:"
        echo "1. Deploy the stack first using: ./deploy.sh"
        echo "2. Check if the stack name is correct (current: $STACK_NAME)"
        echo "3. Check if the service name is correct (current: $SERVICE_NAME)"
        exit 1
    fi
    
    echo "Updating service: \$SERVICE_FULL_NAME"
    echo "New image: $IMAGE_NAME"
    echo ""
    
    docker service update --image "$IMAGE_NAME" "\$SERVICE_FULL_NAME"
    
    if [ \$? -eq 0 ]; then
        echo ""
        echo "Service update initiated successfully!"
        echo ""
        echo "Checking service status..."
        docker service ps "\$SERVICE_FULL_NAME" --no-trunc
    else
        echo "Error: Failed to update service"
        exit 1
    fi
EOF

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Deployment Complete!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "Service: ${STACK_NAME}_${SERVICE_NAME}"
    echo "Image:   $IMAGE_NAME"
    echo ""
    echo "To check service status:"
    echo -e "${YELLOW}  ssh user@$MANAGER_IP 'docker service ps ${STACK_NAME}_${SERVICE_NAME}'${NC}"
    echo ""
    echo "To view logs:"
    echo -e "${YELLOW}  ssh user@$MANAGER_IP 'docker service logs -f ${STACK_NAME}_${SERVICE_NAME}'${NC}"
else
    echo -e "${RED}Error: Deployment failed${NC}"
    exit 1
fi
