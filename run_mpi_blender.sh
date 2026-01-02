#!/bin/bash
# Example MPI-aware wrapper for Blender rendering inside container
# Called as: mpirun -np <N> /usr/local/bin/run_mpi_blender.sh -- <blend-file> --frame <frame> ...

# Pull arguments for Blender
BLEND_FILE="$1"
shift

# Bind GPUs using CUDA_VISIBLE_DEVICES if needed (Slurm will already set)
echo "Starting Blender on $(hostname) with args: ${BLEND_FILE} $@"
# Use Blender's --background and --engine CYCLES with GPU settings
blender --background "${BLEND_FILE}" --render-output //render_#### --render-frame "$@" --engine CYCLES