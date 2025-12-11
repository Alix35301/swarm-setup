# MariaDB Galera Cluster Deployment Guide

## Server Configuration

- **Server 1 (Bootstrap Node)**: 10.242.254.29 → `docker-compose.node1.yml`
- **Server 2**: 10.242.254.30 → `docker-compose.node2.yml`
- **Server 3**: 10.242.254.31 → `docker-compose.node3.yml`

## Prerequisites

1. Docker and Docker Compose installed on all three servers
2. Network connectivity between servers (ports 3306, 4567, 4444, 4568)
3. Firewall rules allowing communication between servers

## Deployment Steps

### Step 1: Copy files to each server

Copy the appropriate docker-compose file to each server:

```bash
# On Server 1 (10.242.254.29)
scp docker-compose.node1.yml user@10.242.254.29:/path/to/deployment/

# On Server 2 (10.242.254.30)
scp docker-compose.node2.yml user@10.242.254.30:/path/to/deployment/

# On Server 3 (10.242.254.31)
scp docker-compose.node3.yml user@10.242.254.31:/path/to/deployment/
```

### Step 2: Create config directory (optional)

On each server, create the config directory:
```bash
mkdir -p galera-config
```

### Step 3: Create .env file (optional)

On each server, create a `.env` file to override default passwords:
```bash
cat > .env << EOF
MYSQL_ROOT_PASSWORD=your_secure_root_password
MYSQL_DATABASE=gems
MYSQL_USER=gems_user
MYSQL_PASSWORD=your_secure_password
EOF
```

### Step 4: Start the cluster

**IMPORTANT: Start Server 1 FIRST (bootstrap node), then the others.**

#### On Server 1 (10.242.254.29) - Bootstrap Node:
```bash
cd /path/to/deployment
docker-compose -f docker-compose.node1.yml up -d
```

Wait for Server 1 to fully start (check logs):
```bash
docker-compose -f docker-compose.node1.yml logs -f mariadb-galera-1
```

#### On Server 2 (10.242.254.30):
```bash
cd /path/to/deployment
docker-compose -f docker-compose.node2.yml up -d
```

#### On Server 3 (10.242.254.31):
```bash
cd /path/to/deployment
docker-compose -f docker-compose.node3.yml up -d
```

## Verification

### Check cluster status

Connect to any node and check cluster size:
```bash
# On Server 1
docker exec -it mariadb-galera-1 mysql -uroot -prootpassword -e "SHOW STATUS LIKE 'wsrep_cluster_size';"

# Should show: wsrep_cluster_size = 3
```

### Check all nodes are synced

```bash
docker exec -it mariadb-galera-1 mysql -uroot -prootpassword -e "SHOW STATUS LIKE 'wsrep_%';"
```

## Connection Information

You can connect to any node:

- **Server 1**: `mysql -h 10.242.254.29 -P 3306 -u gems_user -pgems_password gems`
- **Server 2**: `mysql -h 10.242.254.30 -P 3306 -u gems_user -pgems_password gems`
- **Server 3**: `mysql -h 10.242.254.31 -P 3306 -u gems_user -pgems_password gems`

## Useful Commands

### View logs
```bash
# On each server
docker-compose -f docker-compose.nodeX.yml logs -f mariadb-galera-X
```

### Stop a node
```bash
docker-compose -f docker-compose.nodeX.yml down
```

### Stop and remove volumes (⚠️ deletes data)
```bash
docker-compose -f docker-compose.nodeX.yml down -v
```

### Restart a node
```bash
docker-compose -f docker-compose.nodeX.yml restart mariadb-galera-X
```

## Troubleshooting

### If cluster doesn't form:

1. **Check network connectivity** between servers:
   ```bash
   # From Server 1, test connectivity to Server 2 and 3
   telnet 10.242.254.30 4567
   telnet 10.242.254.31 4567
   ```

2. **Check firewall rules** - ensure ports 3306, 4567, 4444, 4568 are open

3. **Check logs** on all nodes:
   ```bash
   docker-compose -f docker-compose.nodeX.yml logs mariadb-galera-X
   ```

### If a node fails to join:

1. Ensure Server 1 (bootstrap) is running first
2. Check that the node can reach Server 1 on port 4567
3. Verify the cluster address in the docker-compose file matches all three IPs

## Important Notes

- **Always start Server 1 first** - it bootstraps the cluster
- All nodes are equal (multi-master) - you can write to any node
- Writes to any node automatically replicate to all other nodes
- Use the same `.env` file on all servers for consistent passwords

