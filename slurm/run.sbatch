#!/bin/bash
#SBATCH -p <gpu partition>
#SBATCH -A <account>
#SBATCH --gres=gpu:1               # one GPU: >= 16 GB for 50 levels, >= 32 GB for 100 levels
#SBATCH -c 4
#SBATCH --mem=80G                  # the first run on a new grid regrids GEBCO on the CPU (~55 GB)
#SBATCH -t 24:00:00                # set to your partition's limit; longer runs are resubmitted (see README)
#SBATCH -o logs/%x-%j.out
# The model run. Submit from the repo root (mkdir -p logs first):  sbatch slurm/run.sbatch my.toml
# The first run downloads data (GLORYS, GEBCO, JRA55), so the node needs internet and the Copernicus variables.
# With restart files in output_dir, a resubmitted job continues from the latest one.
cd $SLURM_SUBMIT_DIR
nvidia-smi -L
julia +1.13 --threads=4 --project=. panarctic.jl ${1:-config.toml}   # threads: background loading of JRA55
