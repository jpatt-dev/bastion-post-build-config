# Bastion Post-Build Configuration

Ansible automation for configuring RHEL 9 bastion hosts for OpenShift operations. This repository provides comprehensive post-deployment configuration for bastion hosts deployed in multiple locations using Ansible Automation Platform (AAP).

**Version:** 1.0  
**Last Updated:** December 2025

## Overview

This Ansible project configures RHEL 9 bastion hosts with all necessary tools, security hardening, and operational capabilities required for OpenShift Container Platform (OCP) operations. The configuration includes comprehensive validation to ensure all components are properly installed and configured.

## Features

- **Multi-version OCP Clients**: OC/kubectl clients (4.16, 4.17, 4.18) with version switching
- **Container Tools**: Helm, Podman, Skopeo for image and package management
- **Operations Tools**: Network diagnostics, debugging utilities, ansible-core for local automation
- **Security Hardening**: SSH username/password authentication, SELinux enforcement, audit logging
- **Kubeconfig Management**: Centralized storage with secure permissions and management script
- **System Configuration**: NTP synchronization, resource monitoring, log rotation
- **Nginx ISO Server Preparation**: Nginx container preparation for serving ISO files from /srv/isos (enabled by default, manual start)
- **Comprehensive Validation**: Automated testing of all components and connectivity

## Repository Structure

```
├── README.md                    # This file
├── ansible.cfg                  # Ansible configuration for standalone use
├── bootstrap.sh                 # Bootstrap script for standalone deployment
├── requirements.yml             # Ansible collections dependencies
├── inventory                    # Localhost inventory for standalone use
├── .gitignore                   # Git ignore patterns
├── group_vars/
│   └── all.yml                 # Global variables and survey inputs
├── host_vars/
│   └── localhost.yml           # Localhost variables for standalone use
├── playbooks/
│   ├── configure-bastion.yml   # Main configuration playbook
│   └── validate-bastion.yml    # Validation and testing playbook
└── roles/
    ├── kubeconfig/             # Kubeconfig management
    ├── nginx-iso-server/       # Nginx ISO server preparation 
    ├── ocp-clients/            # OCP client installation
    ├── ocp-tools/              # Container and ops tools
    ├── security-hardening/     # Security configurations
    ├── system-config/          # System-level settings
    └── validation/             # Validation tasks
```

## Requirements

- Target Systems: RHEL 9.x (registered with enabled repositories for package downloads/updates)
- Ansible: >= 2.12
- Collections: ansible.posix (auto-installed)
- Privileges: sudo/root access on target systems
- Network: Internet access for package downloads

## Getting Started

**For bootstrapping directly on the bastion host:** See the [Standalone Deployment](#standalone-deployment-without-aap) section for complete setup instructions.

**For Ansible Automation Platform (AAP) deployment:** Configure the Job Template as described in the AAP Integration section below.

## Ansible Automation Platform Integration

This repository is designed for AAP deployment with survey-driven configuration.

### Job Template Configuration

**Configure Bastion Template**
- Playbook: `playbooks/configure-bastion.yml`
- Inventory: Your bastion hosts inventory
- Survey: Required (see Survey Configuration below)

**Validate Bastion Template**  
- Playbook: `playbooks/validate-bastion.yml`
- Inventory: Your bastion hosts inventory
- Survey: Optional (same as configure for consistency)

### Survey Configuration

Create these survey questions in your AAP Job Templates:

**OCP API Testing**
```
Question: OCP API Endpoints
Variable: survey_api_endpoints
Type: Text
Description: Comma-separated list of OCP API endpoints (IPs or hostnames)
Default: api.prod-cluster.company.com,10.100.50.10

Question: OCP API Ports
Variable: survey_api_ports  
Type: Text
Description: Comma-separated list of API ports (leave empty to use 6443 for all)
Default: 6443,6443
```

**NTP Server Configuration**
```
Question: NTP Servers
Variable: survey_ntp_servers_input
Type: Text
Description: Comma-separated list of NTP servers for time synchronization
Default: time.nist.gov,time-a.nist.gov
```

**Nginx ISO Server Configuration**
```
Question: Enable Nginx ISO Server
Variable: survey_nginx_enabled_input
Type: Multiple Choice (yes/no)
Default: yes
Description: Disable nginx container preparation (enabled by default - set to 'no' to disable)

Question: Nginx Server Port
Variable: survey_nginx_port_input
Type: Text
Default: 8080
Description: Port for nginx ISO server (default 8080)

Question: Cluster Name for ISO Directory
Variable: survey_cluster_name_input
Type: Text
Default: cluster-default
Description: Creates directory /srv/<cluster-name> for ISO storage
```

### Example Survey Inputs

**Production Environment**
```
OCP API Endpoints: api.prod-east.company.com,api.prod-west.company.com  
OCP API Ports: 6443,6443
NTP Servers: ntp1.company.com,ntp2.company.com
```

**Development Environment**
```
OCP API Endpoints: api.dev-cluster.company.com
OCP API Ports: (empty - defaults to 6443)
NTP Servers: (empty - uses NIST default servers)
```

## Usage Examples

### OCP Client Version Switching
```bash
# Use default version (4.18)
oc get nodes

# Use specific version
oc 4.16 get nodes
oc 4.17 get nodes
```

### Kubeconfig Management
```bash
# List available kubeconfigs
kubeconfig-manager list

# Add a new kubeconfig
kubeconfig-manager add production ~/.kube/config

# Set active kubeconfig
kubeconfig-manager set production

# Show kubeconfig path
kubeconfig-manager show production
```

### Validation Commands
```bash
# Test all tools
ansible-playbook -i inventory playbooks/validate-bastion.yml

# Test specific components
ansible-playbook -i inventory playbooks/validate-bastion.yml --tags validation
```

### Nginx ISO Server Preparation (if enabled)
```bash
# After Ansible completes preparation, manually start the container:
podman run -dt --name nginx-iso-server \
  -v /srv/isos:/usr/share/nginx/html:ro,Z \
  -p 8080:80 docker.io/library/nginx

# Check container status
podman ps | grep nginx-iso-server

# Add ISO files to the directory
cp rhcos-installer.iso /srv/cluster-name/
cp ocp-installer.iso /srv/cluster-name/

# Access ISO files directly (directory browsing shows 403 - this is expected)
curl -I http://bastion-host:8080/rhcos-installer.iso
wget http://bastion-host:8080/ocp-installer.iso

# Container management
podman stop nginx-iso-server
podman start nginx-iso-server
podman restart nginx-iso-server
podman logs nginx-iso-server
```

## Customization

- Override defaults in `group_vars/all.yml` or `host_vars/localhost.yml`.
- Common tweaks:

```yaml
oc_client_versions:
  - "4.16"
  - "4.17"
  - "4.18"
default_ntp_servers:
  - "ntp1.company.com"
  - "ntp2.company.com"
nginx_enabled: true
survey_ocp_clusters: []
```

## Post-Configuration Tasks

After successful deployment:

1. Add kubeconfigs to `/etc/ocp/kubeconfigs/<cluster-name>/config`
2. Test connectivity: `oc get nodes`
3. Verify tools: `helm version`, `podman version`
4. Check security: `getenforce`, `systemctl status auditd`

## Validation and Verification

Both playbooks include comprehensive validation that verifies all configuration requirements. The validation role provides detailed status reporting for all components.

### Validation Categories
- **Tooling**: OCP clients, container tools, debugging utilities
- **Security**: SELinux, SSH password authentication, audit logging  
- **Networking**: NTP, DNS, API connectivity
- **System**: Permissions, monitoring, system information

### Sample Validation Output
```
==================================================
           BASTION CONFIGURATION VALIDATION
==================================================

1. TOOLING - CORE OCP:
   OC Client Versions: ['oc-4.16', 'oc-4.17', 'oc-4.18']
   OC Wrapper: INSTALLED
   kubectl Wrapper: INSTALLED
   Helm: INSTALLED
   Podman: INSTALLED
   Skopeo: INSTALLED

[Additional sections showing detailed status....]

==================================================
           CONFIGURATION COMPLETE
==================================================
```

## Troubleshooting

### Common Issues

- **Permission errors**: Ensure sudo access on target systems
- **Package installation failures**: Check internet connectivity and repositories
- **API connectivity tests**: Verify cluster endpoints are accessible
- **Validation failures**: Review output for missing components, re-run configure playbook after fixes

## Standalone Deployment (Without AAP)

For environments without AAP, run everything locally with a minimal setup.

**Prerequisites:** RHEL 9.x, sudo/root, internet access, registered system with enabled repositories (to download packages/updates).

**Bootstrap and run (localhost)**
```bash
# 1) Transfer bootstrap.sh to the host (scp/rsync/etc.)
# 2) Make it executable
chmod +x ./bootstrap.sh

# 3) Run bootstrap (installs ansible-core, base deps, and collections)
sudo ./bootstrap.sh

# 4) Create a working dir and clone the repo
mkdir git && cd git
git clone <repo> bastion-config
cd bastion-config

# 5) Create the inventory file (excluded from git)
cat > inventory <<'EOF'
[bastion_hosts]
localhost ansible_connection=local ansible_python_interpreter=/usr/bin/python3

[bastion_hosts:vars]
ansible_become=true
# Optional: Override default variables here
# oc_client_versions=["4.16","4.17","4.18"]
# survey_enable_ssh_restrictions=false
# survey_ssh_allowed_subnets=[]
# survey_ssh_allowed_users=[]
EOF

# 6) Ensure collections are present (idempotent)
ansible-galaxy collection install -r requirements.yml

# 7) Run configuration
sudo ansible-playbook -i inventory playbooks/configure-bastion.yml

# 8) Run validation
sudo ansible-playbook -i inventory playbooks/validate-bastion.yml
```

Notes:
- The `inventory` file is excluded from version control (`.gitignore`) and must be created during bootstrap.
- Use `host_vars/localhost.yml` to override defaults if needed (e.g., NTP servers, API targets, nginx toggle).
