# Manual Deployment Scripts

These scripts allow you to manually build, push, and deploy Docker images to your GitLab registry and Docker Swarm without using GitLab CI/CD.

## Scripts

### 1. `build-and-push.sh` - Build and Push Images

Builds Docker images and pushes them to GitLab registry.

**Usage:**
```bash
./build-and-push.sh <service-name> [tag] [dockerfile]
```

**Examples:**
```bash
# Build and push gems-workspace-web with latest tag
./build-and-push.sh gems-workspace-web

# Build and push with specific tag
./build-and-push.sh gems-workspace-web v1.0.0

# Build and push with custom Dockerfile
./build-and-push.sh gems-workspace-web latest docker/training/Dockerfile
```

**What it does:**
1. Reads deploy token from `../deploy_token` file
2. Logs in to GitLab registry (`git.egov.mv`)
3. Builds the Docker image
4. Tags image with both specified tag and `latest`
5. Pushes images to registry

---

### 2. `deploy-to-swarm.sh` - Deploy to Docker Swarm

Deploys an already-built image to Docker Swarm.

**Usage:**
```bash
./deploy-to-swarm.sh <service-name> [tag] [manager-ip]
```

**Examples:**
```bash
# Deploy latest image
./deploy-to-swarm.sh gems-workspace-web

# Deploy specific version
./deploy-to-swarm.sh gems-workspace-web v1.0.0

# Deploy to specific manager node
./deploy-to-swarm.sh gems-workspace-web latest 10.242.254.26
```

**What it does:**
1. Connects to Docker Swarm manager node via SSH
2. Updates the service with new image
3. Shows service status

**Note:** Requires SSH access to manager node. You may need to configure SSH keys or enter password.

---

### 3. `full-deploy.sh` - Complete Pipeline

Builds, pushes, and deploys in one command.

**Usage:**
```bash
./full-deploy.sh <service-name> [tag] [dockerfile] [manager-ip]
```

**Examples:**
```bash
# Full deployment with defaults
./full-deploy.sh gems-workspace-web

# Full deployment with all options
./full-deploy.sh gems-workspace-web v1.0.0 docker/training/Dockerfile 10.242.254.25
```

**What it does:**
1. Runs `build-and-push.sh` to build and push image
2. Asks if you want to deploy
3. Runs `deploy-to-swarm.sh` to deploy to swarm

---

## Available Services

- `gems-workspace-web`
- `gems-api`
- `calendar-api`
- `notifications`
- `opal`
- `jade`
- `topaz`
- `citrine`

---

## Prerequisites

1. **Docker installed** on your local machine
2. **Deploy token file** at `../deploy_token` with format:
   ```
   # training 
   <deploy-token-password>
   <deploy-token-username>
   ```
3. **SSH access** to Docker Swarm manager node (for deployment)
4. **Service directories** in workspace root (e.g., `../gems-workspace-web`)

---

## Configuration

The scripts use these default values (can be modified in scripts):

- **Registry:** `git.egov.mv`
- **Group:** `ncit_new`
- **Project Path:** `gems-workspace`
- **Stack Name:** `gems-stack`
- **Default Manager IP:** `10.242.254.25`
- **GitLab Host IP:** `10.242.3.21` (for --add-host)

---

## Quick Start

### Deploy gems-workspace-web

```bash
cd deployment/docker-swarm

# Option 1: Full pipeline (build + push + deploy)
./full-deploy.sh gems-workspace-web

# Option 2: Step by step
./build-and-push.sh gems-workspace-web
./deploy-to-swarm.sh gems-workspace-web
```

### Deploy all services

```bash
cd deployment/docker-swarm

for service in gems-workspace-web gems-api calendar-api notifications opal jade topaz citrine; do
    echo "Deploying $service..."
    ./full-deploy.sh $service
done
```

---

## Troubleshooting

### Build fails
- Check if Dockerfile exists: `ls <service-dir>/docker/training/Dockerfile`
- Check if service directory exists
- Verify Docker is running: `docker ps`

### Push fails
- Check deploy token in `../deploy_token` file
- Verify registry URL is correct: `git.egov.mv`
- Try manual login: `docker login git.egov.mv`

### Deploy fails
- Check SSH access to manager node
- Verify service name in swarm: `docker service ls`
- Check if image exists in registry
- Verify manager IP is correct

### Image not found in swarm
- Make sure image was pushed successfully
- Check image name matches exactly
- Verify registry authentication on swarm nodes

---

## Manual Commands

If scripts don't work, you can run commands manually:

### Build and Push
```bash
# Login
docker login git.egov.mv
# Username: gitlab+deploy-token-75
# Password: gldt-ocatrGRXFo96rgwt2R31

# Build
cd gems-workspace-web
docker build -f docker/training/Dockerfile \
  -t git.egov.mv/ncit_new/gems-workspace/gems-workspace-web:latest \
  --add-host git.egov.mv:10.242.3.21 \
  .

# Push
docker push git.egov.mv/ncit_new/gems-workspace/gems-workspace-web:latest
```

### Deploy
```bash
# SSH to manager
ssh user@10.242.254.25

# Update service
docker service update \
  --image git.egov.mv/ncit_new/gems-workspace/gems-workspace-web:latest \
  gems-stack_gems-workspace-web
```

---

## Tips

1. **Use tags for versions:** Always tag with version numbers for easy rollback
   ```bash
   ./build-and-push.sh gems-workspace-web v1.2.3
   ```

2. **Check before deploying:** Verify image exists in registry before deploying
   ```bash
   docker pull git.egov.mv/ncit_new/gems-workspace/gems-workspace-web:latest
   ```

3. **Monitor deployment:** Watch service logs during deployment
   ```bash
   ssh user@10.242.254.25 'docker service logs -f gems-stack_gems-workspace-web'
   ```

4. **Rollback:** If deployment fails, rollback to previous version
   ```bash
   ./deploy-to-swarm.sh gems-workspace-web v1.2.2
   ```
