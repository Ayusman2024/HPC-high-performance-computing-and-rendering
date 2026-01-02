# AWS MPI + GPU Render Farm (ParallelCluster + Slurm)

Overview
- AWS ParallelCluster (Slurm) cluster configured for GPU + EFA (low-latency MPI) and FSx for Lustre linked to S3.
- Head node: on-demand, runs Slurm controller, scheduler UI, license server if needed.
- Compute nodes: GPU instances (p4d/p3/g5 families) with EFA enabled for MPI. Mixed spot/on‑demand strategy recommended.
- Storage: FSx for Lustre mounted to /shared (high-throughput scratch). S3 for long-term assets and outputs.
- Container runtime: NVIDIA container toolkit (Docker) or Singularity/Apptainer for user containers.
- Examples: Slurm MPI job and Slurm array job for frame rendering.

Prerequisites
- AWS ParallelCluster installed (pcluster v3+). See: https://docs.aws.amazon.com/parallelcluster/latest/ug/what-is-aws-parallelcluster.html
- IAM permissions to create ParallelCluster, EC2 instances with EFA, FSx for Lustre, VPC resources, and required roles.
- Increase EC2/GPU instance quotas in your AWS account for desired instance types (p4d, p3, g5).
- S3 bucket for assets: replace `your-bucket-name` in configs/scripts.

Quick steps
1. Edit `pcluster-config.yaml` with your region, cluster name, keypair, and S3 bucket.
2. Create FSx or allow ParallelCluster to create it (config supports FSx linked to S3).
3. pcluster create -c pcluster-config.yaml my-render-cluster
4. SSH to head node, verify /shared is mounted, and build/pull worker container image.
5. Submit example jobs: `sbatch slurm_mpi_render.sh` or `sbatch -a 1-240 slurm_frame_array.sh` (example array).

Notes & tips
- Instance choices: p4d.24xlarge gives A100 + EFA; cheaper alternatives: p3dn (V100 + EFA), g5 (A10G but verify EFA support/requirements).
- EFA support: ensure chosen instance type in your region supports EFA.
- For renderers requiring license servers, run license server on head node (on-demand).
- Use spot for worker nodes, but keep head node and license server on on-demand.
- Benchmark representative frames to choose best GPU family and right-size node counts.
