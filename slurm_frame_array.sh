#!/bin/bash
#SBATCH --job-name=frame-render
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --gres=gpu:1
#SBATCH --time=00:30:00
#SBATCH --partition=compute
#SBATCH --output=logs/frame-%A_%a.out
#SBATCH --error=logs/frame-%A_%a.err
#SBATCH --array=1-240%50  # render frames 1..240 with concurrency limit 50

FRAME=${SLURM_ARRAY_TASK_ID}
S3_ASSET_PATH=s3://your-bucket-name/assets/scene.blend
LOCAL_SCENE=/shared/scene.blend
LOCAL_OUTPUT=/shared/frames/frame_${FRAME}.png

# Stage scene (first task staging is fine)
if [ ! -f ${LOCAL_SCENE} ]; then
  aws s3 cp ${S3_ASSET_PATH} ${LOCAL_SCENE}
fi

# Ensure container image present
docker pull myorg/blender-mpi:latest || true

# Run Blender for a single frame (use GPU tile settings in Blender prefs)
docker run --rm --gpus all -v /shared:/shared myorg/blender-mpi:latest /shared/scene.blend --render-frame ${FRAME}

# Optionally upload completed frame to S3
aws s3 cp ${LOCAL_OUTPUT} s3://your-bucket-name/outputs/frame_${FRAME}.png