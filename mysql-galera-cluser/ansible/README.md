# Ansible Playbook for MariaDB Galera Cluster Setup

This Ansible playbook automates the setup of 3 nodes for MariaDB Galera Cluster deployment.

## Prerequisites

1. Ansible installed on your control machine:
   ```bash
   pip install ansible
   # or
   sudo apt install ansible
   ```

2. SSH access to all 3 nodes (10.242.254.29, 10.242.254.30, 10.242.254.31)
3. Sudo privileges on all nodes
4. Python 3 installed on all nodes

## Configuration

### Inventory File

Edit `inventory.ini` to set:
- SSH user (default: `ubuntu`)
- Deployment path (default: `/opt/mysql-galera-cluster`)
- MySQL credentials (defaults provided, change for production!)

### Customize Variables

You can override variables in several ways:

1. **In inventory.ini** (under `[galera_nodes:vars]`)
2. **Via command line**:
   ```bash
   ansible-playbook playbook.yml -e "mysql_root_password=secure_password"
   ```
3. **Via vars file**:
   ```bash
   ansible-playbook playbook.yml -e "@vars.yml"
   ```

## Usage

### Basic Usage

```bash
cd ansible
ansible-playbook playbook.yml
```

### With Custom Inventory

```bash
ansible-playbook playbook.yml -i inventory.ini
```

### With SSH Password (if not using SSH keys)

**Option 1: Add password to inventory file**
Edit `inventory.ini` and add `ansible_password='your_password'` to each node:
```ini
node1 ansible_host=10.242.254.29 ansible_user=ubuntu ansible_password='your_password'
```

**Option 2: Use --ask-pass flag**
```bash
ansible-playbook playbook.yml --ask-pass
```

**Option 3: Set password in group vars**
Uncomment and set `ansible_password` in the `[galera_nodes:vars]` section of `inventory.ini`

### With Sudo Password

```bash
ansible-playbook playbook.yml --ask-become-pass
```

### Run on Specific Node

```bash
ansible-playbook playbook.yml --limit node1
```

## What the Playbook Does

1. **Installs Docker** - Latest Docker CE from official repository
2. **Installs Docker Compose** - Both plugin and standalone versions
3. **Configures Firewall** - Opens required ports:
   - 22 (SSH)
   - 3306 (MySQL)
   - 4567 (Galera replication)
   - 4444 (State Snapshot Transfer)
   - 4568 (Incremental State Transfer)
4. **Allows Inter-node Communication** - Configures UFW to allow traffic between Galera nodes
5. **Creates Deployment Directory** - Sets up `/opt/mysql-galera-cluster` (or custom path)
6. **Copies Docker Compose Files** - Copies the appropriate compose file to each node
7. **Creates .env File** - Generates environment file with MySQL credentials

## After Running the Setup Playbook

Once the setup playbook completes successfully, you can start the cluster using the start-cluster playbook.

## Starting the Cluster

### Using Ansible (Recommended)

Use the `start-cluster.yml` playbook to automatically start all nodes in the correct order:

```bash
ansible-playbook start-cluster.yml
```

This playbook will:
1. Start node1 first (bootstrap node)
2. Wait for node1 to be ready
3. Start node2 and node3 sequentially
4. Verify the cluster status

### Manual Start (Alternative)

If you prefer to start manually:

1. **SSH to node1** (bootstrap node):
   ```bash
   ssh ubuntu@10.242.254.29
   cd /opt/mysql-galera-cluster
   docker-compose up -d
   ```

2. **Wait for node1 to start**, then check logs:
   ```bash
   docker-compose logs -f mariadb-galera-1
   ```

3. **SSH to node2**:
   ```bash
   ssh ubuntu@10.242.254.30
   cd /opt/mysql-galera-cluster
   docker-compose up -d
   ```

4. **SSH to node3**:
   ```bash
   ssh ubuntu@10.242.254.31
   cd /opt/mysql-galera-cluster
   docker-compose up -d
   ```

5. **Verify cluster**:
   ```bash
   docker exec -it mariadb-galera-1 mysql -uroot -prootpassword -e "SHOW STATUS LIKE 'wsrep_cluster_size';"
   ```

## Troubleshooting

### Test Connectivity

```bash
ansible all -m ping
```

### Check if Docker is Running

```bash
ansible all -m shell -a "systemctl status docker"
```

### Check Firewall Status

```bash
ansible all -m shell -a "ufw status"
```

### View Logs on Remote Nodes

```bash
ansible node1 -m shell -a "cd /opt/mysql-galera-cluster && docker-compose logs mariadb-galera-1"
```

## Security Notes

⚠️ **Important**: The default passwords in `inventory.ini` are for development only. For production:

1. Use strong, unique passwords
2. Consider using Ansible Vault to encrypt sensitive variables:
   ```bash
   ansible-vault create group_vars/galera_nodes/vault.yml
   ```
3. Store passwords in vault and reference them in playbook

## Additional Playbooks

### Start Cluster

```bash
ansible-playbook start-cluster.yml
```

Starts the MariaDB Galera cluster in the correct order (node1 first, then others).

### Health Check

Check the health status of all nodes and the cluster:

```bash
ansible-playbook healthcheck.yml
```

This playbook will:
- Check if containers are running
- Verify MySQL connectivity on each node
- Check cluster size and status
- Verify WSREP (Galera) status on each node
- Display overall cluster health summary
- Show cluster members and configuration

### Stop Cluster

To stop the cluster, you can create a stop playbook or manually run:
```bash
ansible all -m shell -a "cd /opt/mysql-galera-cluster && docker-compose down"
```

## Files Structure

```
ansible/
├── ansible.cfg          # Ansible configuration
├── inventory.ini         # Inventory file with node definitions
├── playbook.yml         # Setup playbook (installs Docker, configures firewall, etc.)
├── start-cluster.yml    # Playbook to start the Galera cluster
├── healthcheck.yml      # Playbook to check cluster health status
├── templates/
│   └── env.j2           # Template for .env file
└── README.md            # This file
```

