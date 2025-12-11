# Docker Swarm Deployment Guide

## Overview

This setup provides a production-ready Docker Swarm cluster with Traefik as a reverse proxy, serving 1 Laravel web application and 6 API services.

## Architecture

- **Manager Nodes**: 2 servers (10.242.254.25, 10.242.254.26) for high availability
- **Worker Nodes**: 2 servers (10.242.254.27, 10.242.254.28)
- **Traefik**: Deployed on manager nodes only
- **Services**: Distributed across all nodes with 2 replicas each

## Services

1. **Traefik** - Reverse proxy and load balancer
2. **gems-workspace-web** - Laravel web application
3. **gems-api** - Main Gems API
4. **calendar-api** - Calendar API service
5. **notifications** - Notifications service
6. **opal** - Opal API service
7. **jade** - Jade API service
8. **topaz** - Topaz API service

## Prerequisites

1. Docker installed on all 4 servers
2. Network connectivity between servers
3. Firewall rules allowing:
   - Port 2377 (Swarm management)
   - Port 7946 (Swarm node communication)
   - Port 4789 (Overlay network)
   - Ports 80, 443 (Traefik HTTP/HTTPS)
   - Port 8080 (Traefik dashboard, optional)

## Server Configuration

- **Manager 1**: 10.242.254.25 (Primary - run init-swarm.sh here)
- **Manager 2**: 10.242.254.26 (Secondary)
- **Worker 1**: 10.242.254.27
- **Worker 2**: 10.242.254.28

## Setup Steps

### 1. Initialize Swarm (on Manager 1 - 10.242.254.25)

You can initialize the swarm using either the bash script or Ansible playbook:

**Option A: Using Ansible (Recommended)**

```bash
cd deployment/docker-swarm

# Method 1: Run against localhost (if you're on the manager node)
ansible-playbook init-swarm.yml -i "localhost," -c local -e swarm_advertise_addr=10.242.254.25

# Method 2: Edit inventory.ini and uncomment the localhost line, then run:
ansible-playbook init-swarm.yml

# Method 3: Run against a remote host (edit inventory.ini first with host details)
ansible-playbook init-swarm.yml -e swarm_advertise_addr=10.242.254.25

# Method 4: Run against a specific host inline
ansible-playbook init-swarm.yml -i "10.242.254.25," -e swarm_advertise_addr=10.242.254.25
```

**Option B: Using Bash Script**

```bash
cd deployment/docker-swarm
chmod +x init-swarm.sh
./init-swarm.sh
```

Both methods will output manager and worker join tokens. Save these tokens.

### 2. Join Manager 2 (10.242.254.26)

SSH into 10.242.254.26 and run the manager join command from step 1:

```bash
docker swarm join --token <MANAGER_TOKEN> 10.242.254.25:2377
```

### 3. Join Workers

SSH into each worker node (10.242.254.27 and 10.242.254.28) and run:

```bash
docker swarm join --token <WORKER_TOKEN> 10.242.254.25:2377
```

### 4. Verify Swarm Status

**Option A: Using Ansible (Recommended)**

```bash
ansible-playbook check-cluster-health.yml
```

This will display a comprehensive health check including:
- Swarm status
- Node summary (total, ready, down)
- All nodes in the cluster
- Deployed stacks and services
- Warnings for any unhealthy nodes

**Option B: Using Docker Commands**

On any manager node, check the swarm status:

```bash
docker node ls
```

You should see all 4 nodes listed.

### 5. Build and Tag Docker Images

Build your application images. You can either:

**Option A: Use local images (for testing)**
```bash
# Build images on each node or use a shared registry
docker build -t gems-workspace-web:latest ../gems-workspace-web
docker build -t gems-api:latest ../gems-api
docker build -t calendar-api:latest ../calendar-api
docker build -t notifications:latest ../notifications
docker build -t opal:latest ../opal
docker build -t jade:latest ../jade
docker build -t topaz:latest ../topaz
```

**Option B: Use Docker Registry (recommended for production)**
```bash
# Build and push to registry
docker build -t your-registry/gems-workspace-web:latest ../gems-workspace-web
docker push your-registry/gems-workspace-web:latest
# ... repeat for other services
```

Then set `REGISTRY=your-registry/` in your `.env` file.

### 6. Configure Environment

```bash
cp .env.example .env
# Edit .env with your actual configuration
nano .env  # or use your preferred editor
```

**Important variables to configure:**
- `DOMAIN` - Your domain name
- `ACME_EMAIL` - Email for Let's Encrypt certificates
- `DB_HOST`, `DB_USERNAME`, `DB_PASSWORD` - Database credentials
- All `APP_KEY` values - Generate using `php artisan key:generate` for each service
- All `*_DB_DATABASE` values - Database names for each service

### 7. Deploy Stack

On a manager node:

```bash
chmod +x deploy.sh
./deploy.sh
```

### 8. Verify Deployment

```bash
# Check all services
docker stack services gems-stack

# Check service status
docker service ls

# View logs for a specific service
docker service logs -f gems-stack_traefik
docker service logs -f gems-stack_gems-workspace-web
docker service logs -f gems-stack_gems-api
```

## Service Management

### Scaling Services

```bash
# Scale a service to 4 replicas
docker service scale gems-stack_gems-api=4

# Scale multiple services
docker service scale gems-stack_gems-api=4 gems-stack_calendar-api=3
```

### Updating Services

```bash
# Update service image
docker service update --image new-image:tag gems-stack_gems-api

# Update environment variables
docker service update --env-add NEW_VAR=value gems-stack_gems-api

# Force update (restart all replicas)
docker service update --force gems-stack_gems-api
```

### Rolling Updates

The stack is configured for rolling updates:
- Updates happen one replica at a time
- 10 second delay between updates
- Automatic rollback on failure

### Viewing Service Details

```bash
# Inspect a service
docker service inspect gems-stack_gems-api

# View service tasks (containers)
docker service ps gems-stack_gems-api

# View service logs
docker service logs -f gems-stack_gems-api
```

## Networking

### Service Discovery

Services can communicate with each other using service names:
- `gems-workspace-web` can reach `gems-api` at `http://gems-api:80`
- All services are on the `backend` network for internal communication
- Traefik is on the `traefik-proxy` network for external access

### External Access

- Traefik Dashboard: `http://traefik.yourdomain.com:8080`
- Web App: `http://workspace.yourdomain.com`
- APIs: `http://api.yourdomain.com`, `http://calendar-api.yourdomain.com`, etc.

## Troubleshooting

### Check Node Status

```bash
docker node ls
```

### Check Service Status

```bash
docker stack services gems-stack
docker service ls
```

### View Service Logs

```bash
# Follow logs
docker service logs -f gems-stack_<service-name>

# View last 100 lines
docker service logs --tail 100 gems-stack_<service-name>
```

### Inspect Service

```bash
docker service inspect gems-stack_<service-name>
```

### Check Service Tasks

```bash
docker service ps gems-stack_<service-name>
```

### Remove and Redeploy

```bash
# Remove stack
docker stack rm gems-stack

# Wait for removal, then redeploy
./deploy.sh
```

### Common Issues

1. **Service not starting**: Check logs with `docker service logs`
2. **Cannot connect to service**: Verify network configuration and service discovery
3. **Traefik not routing**: Check Traefik labels and service discovery
4. **Database connection issues**: Verify DB_HOST, credentials, and network connectivity

## Maintenance

### Update Stack

1. Update your images
2. Update `.env` if needed
3. Run `./deploy.sh` again (Docker Swarm will perform rolling updates)

### Backup

Ensure you have backups of:
- Database (external to swarm)
- Environment files (`.env`)
- Docker images (if using private registry)

### Monitoring

Consider adding monitoring services:
- Prometheus for metrics
- Grafana for visualization
- ELK stack for log aggregation

## Security Considerations

1. **Firewall**: Only expose necessary ports (80, 443)
2. **TLS/SSL**: Configure Let's Encrypt in Traefik for HTTPS
3. **Secrets**: Use Docker secrets for sensitive data (passwords, keys)
4. **Network**: Use internal networks for backend services
5. **Updates**: Keep Docker and images updated

## Removing the Stack

```bash
docker stack rm gems-stack
```

## Leaving Swarm

To remove a node from the swarm:

```bash
# On the node to remove
docker swarm leave

# If it's a manager, use --force
docker swarm leave --force
```

## Additional Resources

- [Docker Swarm Documentation](https://docs.docker.com/engine/swarm/)
- [Traefik Documentation](https://doc.traefik.io/traefik/)
- [Docker Stack Deploy](https://docs.docker.com/engine/reference/commandline/stack_deploy/)
