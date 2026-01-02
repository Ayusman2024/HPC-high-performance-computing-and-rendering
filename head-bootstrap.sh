#!/bin/bash
# Head node bootstrap (run as cloud-init or from head node after creation)
set -euo pipefail
LOG=/var/log/head-bootstrap.log
exec > >(tee -a ${LOG}) 2>&1

# Basic packages
if command -v yum >/dev/null 2>&1; then
  sudo yum update -y
  sudo yum install -y git jq python3 python3-pip
else
  sudo apt-get update -y
  sudo apt-get install -y git jq python3 python3-pip
fi

# Install awscli v2 if not present
if ! command -v aws >/dev/null 2>&1; then
  curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
  unzip /tmp/awscliv2.zip -d /tmp
  sudo /tmp/aws/install -i /usr/local/aws -b /usr/local/bin
fi

# Mount check (FSx Lustre should be auto-mounted by ParallelCluster to /shared)
if [ ! -d /shared ]; then
  sudo mkdir -p /shared
fi
echo "$(date) - Head bootstrap complete"