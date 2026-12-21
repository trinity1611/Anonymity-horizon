#!/bin/bash
#SBATCH --job-name=ct_c3
#SBATCH --partition=normal
#SBATCH --nodelist=n1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=04:00:00
#SBATCH --output=logs/ct_c3_%j.out
#
# Combined theory, C3 (docs/PREREGISTRATION_C3.md): the offset c derived from the Gaussian identification model,
# compared with the observed C1 and C2 transitions. Reads ~/ct-results/c1 and ~/ct-results/c2 (features/ and
# analysis/), writes ~/ct-results/c3/. CPU only, no data extraction, nothing downloaded.
#   cd ~/combined-theory && sbatch cluster/ct_c3.sbatch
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
echo "=== ct_c3 job=$SLURM_JOB_ID node=$(hostname) $(date -Is)"
echo "    preregistration md5: $(md5sum docs/PREREGISTRATION_C3.md | cut -d' ' -f1)"
PY="${CT_PYTHON:-$HOME/envs/gc-eval/bin/python}"
[ -x "$PY" ] || die "python not found: $PY"
"$PY" -I -u experiments/run.py offset --c1 "$R/c1" --c2dir "$R/c2" --out "$R/c3" || die "offset analysis failed"
echo "=== done: $R/c3  $(date -Is)"
exit 0
