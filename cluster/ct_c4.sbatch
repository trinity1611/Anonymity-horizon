#!/bin/bash
#SBATCH --job-name=ct_c4
#SBATCH --partition=normal
#SBATCH --nodelist=n1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=03:00:00
#SBATCH --output=logs/ct_c4_%j.out
#
# Combined theory, C4 (docs/PREREGISTRATION_C4.md): nonlinear content-preserving anonymisers (trained and random) and
# an amplifying control, at population level, vs the derived floor. Reads ~/ct-results/c1 and ~/ct-results/c2 (features/ and
# analysis/), writes ~/ct-results/c4/. CPU only, no data extraction, nothing downloaded.
#   cd ~/combined-theory && sbatch cluster/ct_c4.sbatch
set -uo pipefail
die() { echo "ERROR: $*" >&2; exit 1; }
CODE="${CT_CODE:-$HOME/combined-theory}"
cd "$CODE" || die "$CODE not found"
mkdir -p logs
export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-8}"
R="$HOME/ct-results"
for e in c1 c2; do
  for f in features/dev.npz features/eval.npz analysis/cells.csv analysis/results.json; do
    [ -f "$R/$e/$f" ] || die "$R/$e/$f not found"
  done
done
echo "=== ct_c4 job=$SLURM_JOB_ID node=$(hostname) $(date -Is)"
echo "    preregistration md5: $(md5sum docs/PREREGISTRATION_C4.md | cut -d' ' -f1)"
PY="${CT_PYTHON:-$HOME/envs/gc-eval/bin/python}"
[ -x "$PY" ] || die "python not found: $PY"
"$PY" -I -u experiments/run.py nonlinear --c1 "$R/c1" --c2dir "$R/c2" --out "$R/c4" || die "C4 analysis failed"
echo "=== done: $R/c4  $(date -Is)"
exit 0
