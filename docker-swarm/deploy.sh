#!/bin/bash

# Docker Swarm Deployment Script

set -e

STACK_NAME=${STACK_NAME:-gems-stack}
COMPOSE_FILE=${COMPOSE_FILE:-docker-stack.yml}
ENV_FILE=${ENV_FILE:-.env}

if [ ! -f "$ENV_FILE" ]; then
    echo "Error: $ENV_FILE not found!"
    echo "Please copy .env.example to .env and configure it."
    exit 1
fi

echo "Deploying stack: $STACK_NAME"
echo "Using compose file: $COMPOSE_FILE"
echo "Using env file: $ENV_FILE"

# Load environment variables
export $(cat $ENV_FILE | grep -v '^#' | xargs)

# Deploy stack
docker stack deploy -c $COMPOSE_FILE $STACK_NAME

echo ""
echo "Stack deployed successfully!"
echo ""
echo "To check status:"
echo "  docker stack services $STACK_NAME"
echo ""
echo "To view logs:"
echo "  docker service logs -f ${STACK_NAME}_<service-name>"
echo ""
echo "To remove stack:"
echo "  docker stack rm $STACK_NAME"
