#!/bin/bash
# Compute node bootstrap: install NVIDIA drivers, container runtime, UCX/EFA libs, and OpenMPI built for UCX/EFA.
# This script will run on each compute node (via ParallelCluster extra_json or custom AMI)
set -euo pipefail
LOG=/var/log/compute-bootstrap.log
exec > >(tee -a ${LOG}) 2>&1

# Detect distro
if command -v yum >/dev/null 2>&1; then
  DISTRO="amzn"
  sudo yum update -y
  sudo yum install -y aws-cli jq
else
  DISTRO="ubuntu"
  sudo apt-get update -y
  sudo apt-get install -y awscli jq
fi

# Install NVIDIA driver and CUDA (use NVIDIA recommended version for instance type)
# For Amazon Linux 2, use the NVIDIA CUDA public repo
# NOTE: For p4d you must use the NVIDIA driver compatible with A100/CUDA 11.x
if [ ! -x /usr/bin/nvidia-smi ]; then
  echo "Installing NVIDIA driver and CUDA..."
  # Use NVIDIA driver packages from NVIDIA or AMI with drivers preinstalled is recommended.
  # Below is a simple approach for Amazon Linux 2. For production, bake AMIs with drivers.
  curl -L -o /tmp/cuda.run https://developer.download.nvidia.com/compute/cuda/11.7.1/local_installers/cuda_11.7.1_515.65.01_linux.run
  sudo sh /tmp/cuda.run --silent --driver --toolkit || echo "Driver install may need a reboot or a prebuilt AMI"
fi

# Install NVIDIA container toolkit (for Docker)
if ! command -v docker >/dev/null 2>&1; then
  # Docker install
  if [ "$DISTRO" = "amzn" ]; then
    sudo amazon-linux-extras install -y docker
  else
    sudo apt-get install -y docker.io
  fi
  sudo systemctl enable docker
  sudo systemctl start docker
  sudo usermod -aG docker ec2-user || true
fi

# Install nvidia-docker2 / container toolkit
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add - || true
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | sudo tee /etc/apt/sources.list.d/nvidia-docker.list || true
if [ "$DISTRO" = "ubuntu" ]; then
  sudo apt-get update
  sudo apt-get install -y nvidia-container-toolkit
  sudo systemctl restart docker
else
  sudo yum install -y nvidia-container-toolkit || true
  sudo systemctl restart docker || true
fi

# Install UCX and EFA libraries (required for MPI over EFA)
# Use Amazon EFA RPM packages or build UCX
echo "Installing EFA/UCX libs..."
if [ "$DISTRO" = "amzn" ]; then
  sudo yum install -y libibverbs libibverbs-utils && echo "ibverbs installed"
  # Install efa package from AWS repo
  curl -sL https://s3.amazonaws.com/efa-installer/efa_installer.sh -o /tmp/efa_installer.sh
  chmod +x /tmp/efa_installer.sh
  sudo /tmp/efa_installer.sh -y
else
  # Ubuntu: use efa-installer as well (may need kernel headers)
  curl -sL https://s3.amazonaws.com/efa-installer/efa_installer.sh -o /tmp/efa_installer.sh
  chmod +x /tmp/efa_installer.sh
  sudo /tmp/efa_installer.sh -y
fi

# Build/install OpenMPI with UCX support (simple approach; consider baking into AMI)
OPENMPI_VERSION=4.1.5
cd /tmp
curl -LO https://download.open-mpi.org/release/open-mpi/v4.1/openmpi-${OPENMPI_VERSION}.tar.gz
tar xzf openmpi-${OPENMPI_VERSION}.tar.gz
cd openmpi-${OPENMPI_VERSION}
./configure --prefix=/opt/openmpi --with-ucx=/usr --enable-mpi-thread-multiple
make -j $(nproc)
sudo make install
sudo ln -s /opt/openmpi/bin/* /usr/local/bin/ || true

# Add /shared ownership fixes if needed
sudo chown -R ec2-user:ec2-user /shared || true

echo "Compute bootstrap complete"