#!/bin/bash
#SBATCH -p <cpu partition with internet>
#SBATCH -A <account>
#SBATCH -c 2
#SBATCH --mem=24G
#SBATCH -t 12:00:00                # ~1 h per edge per month of strips; split long periods with DAYS (see README)
#SBATCH -o logs/%x-%j.out
# GLORYS boundary strips for one edge. Submit from the repo root (mkdir -p logs first):
#   sbatch slurm/prepare_boundaries.sbatch atlantic my.toml
#   sbatch slurm/prepare_boundaries.sbatch pacific  my.toml
# Needs COPERNICUSMARINE_SERVICE_USERNAME / _PASSWORD exported in the submitting shell. A stopped job continues
# where it stopped when resubmitted (days already written are skipped).
cd $SLURM_SUBMIT_DIR
EDGES=${1:?usage: sbatch slurm/prepare_boundaries.sbatch atlantic|pacific [config.toml]} julia +1.13 --project=. prepare_boundaries.jl ${2:-config.toml}
