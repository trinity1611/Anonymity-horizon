#!/bin/bash
#SBATCH --job-name=ct_c4b
#SBATCH --partition=normal
#SBATCH --nodelist=n1
#SBATCH --cpus-per-task=16
#SBATCH --mem=64G
#SBATCH --time=04:00:00
#SBATCH --output=logs/ct_c4b_%j.out
#
# Combined theory, C4b (docs/PREREGISTRATION_C4B.md): C4 with a stronger control decoder fitted on train-clean-100
# speakers. Reads /data/mh/voice-anon/train-clean-100.tar.gz (read only, extracted to scratch) and the C1/C2 features
# in ~/ct-results; writes ~/ct-results/c4b/ (+ features/train100.npz). n1 CPU, nothing downloaded.
#   cd ~/combined-theory && sbatch cluster/ct_c4b.sbatch
set -uo pipefail
die() { echo "ERROR: $*" >&2; exit 1; }
CODE="${CT_CODE:-$HOME/combined-theory}"
cd "$CODE" || die "$CODE not found"
TEAM="${ANON_TEAM:-mh}"
WORK="/scratch/$TEAM/$USER/$SLURM_JOB_ID"
mkdir -p "$WORK"/{data,tmp,hf} logs || die "cannot create $WORK"
export TMPDIR="$WORK/tmp" HF_HOME="$WORK/hf" HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 HF_DATASETS_OFFLINE=1
export GC_ASSETS="${GC_ASSETS:-$HOME/voice-anon-assets}" OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-16}"
R="$HOME/ct-results"
OUT="$R/c4b"
mkdir -p "$OUT/features"
for e in c1 c2; do for f in features/dev.npz features/eval.npz; do [ -f "$R/$e/$f" ] || die "$R/$e/$f not found"; done; done
echo "=== ct_c4b job=$SLURM_JOB_ID node=$(hostname) $(date -Is)"
echo "    preregistration md5: $(md5sum docs/PREREGISTRATION_C4B.md | cut -d' ' -f1)"
PY="${CT_PYTHON:-$HOME/envs/gc-eval/bin/python}"
[ -x "$PY" ] || die "python not found: $PY"
FAILED=""
if [ ! -f "$OUT/features/train100.npz" ]; then
  A="/data/mh/voice-anon/train-clean-100.tar.gz"
  [ -f "$A" ] || die "$A not found"
  echo "    extracting $A  $(date -Is)"; tar -xzf "$A" -C "$WORK/data" || die "extraction failed"
  "$PY" -I -u experiments/run.py extract --root "$WORK/data" --subset train-clean-100 --max-utt 15 --min-utt 10 \
    --out "$OUT/features/train100.npz" --device cpu || FAILED="extract train-clean-100"
fi
if [ -z "$FAILED" ]; then
  "$PY" -I -u experiments/run.py nonlinear --c1 "$R/c1" --c2dir "$R/c2" --train "$OUT/features/train100.npz" \
    --out "$OUT/analysis" || FAILED="C4b analysis"
fi
rm -rf "$WORK"
[ -n "$FAILED" ] && die "$FAILED failed; outputs so far in $OUT"
echo "=== done: $OUT  $(date -Is)"
exit 0
