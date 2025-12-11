#!/bin/bash

# Docker Swarm Initialization Script
# Run this on the first manager node
# Usage: ./init-swarm.sh [IP_ADDRESS]
#   If IP_ADDRESS is not provided, it will try to auto-detect

set -e

# Get IP address from parameter, environment variable, or auto-detect
if [ -n "$1" ]; then
    ADVERTISE_ADDR="$1"
elif [ -n "$SWARM_ADVERTISE_ADDR" ]; then
    ADVERTISE_ADDR="$SWARM_ADVERTISE_ADDR"
else
    # Try to auto-detect IP address
    echo "Auto-detecting IP address..."
    
    # Try to get IP from common network interfaces
    ADVERTISE_ADDR=$(ip route get 8.8.8.8 2>/dev/null | grep -oP 'src \K\S+' || \
                     hostname -I | awk '{print $1}' || \
                     ip addr show | grep -oP 'inet \K[\d.]+' | grep -v '^127\.' | head -1)
    
    if [ -z "$ADVERTISE_ADDR" ]; then
        echo "Error: Could not auto-detect IP address."
        echo "Please specify the IP address:"
        echo "  ./init-swarm.sh <IP_ADDRESS>"
        echo "  or set SWARM_ADVERTISE_ADDR environment variable"
        exit 1
    fi
    
    echo "Detected IP address: $ADVERTISE_ADDR"
fi

echo "Initializing Docker Swarm with advertise address: $ADVERTISE_ADDR..."

# Initialize swarm on first manager
docker swarm init --advertise-addr "$ADVERTISE_ADDR"

# Get join tokens
MANAGER_TOKEN=$(docker swarm join-token manager -q)
WORKER_TOKEN=$(docker swarm join-token worker -q)

echo ""
echo "=========================================="
echo "Swarm initialized successfully!"
echo "=========================================="
echo ""
echo "Manager Token: $MANAGER_TOKEN"
echo "Worker Token: $WORKER_TOKEN"
echo ""
echo "To add manager nodes, run on other manager:"
echo "  docker swarm join --token $MANAGER_TOKEN $ADVERTISE_ADDR:2377"
echo ""
echo "To add worker nodes, run on workers:"
echo "  docker swarm join --token $WORKER_TOKEN $ADVERTISE_ADDR:2377"
echo ""
echo "=========================================="
