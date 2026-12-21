#!/bin/bash
#SBATCH --job-name=ct_c1
#SBATCH --partition=normal
#SBATCH --exclude=n1,n3,n4
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=8
#SBATCH --mem=64G
#SBATCH --time=08:00:00
#SBATCH --output=logs/ct_c1_%j.out
#
# Combined theory, experiment C1 (docs/PREREGISTRATION_C1.md): feature extraction on one GPU (n2), then the analysis.
# Reads /data/mh/voice-anon/{dev,test}-clean.tar.gz (read-only, extracted to scratch); models from ~/voice-anon-assets;
# Python from the geometric-coupling evaluation env (~/envs/gc-eval). Nothing is downloaded.
# Results: ~/ct-results/c1/  (features/ is reused if the job is rerun; analysis/ must not exist yet)
#   cd ~/combined-theory && sbatch cluster/ct_c1.sbatch
set -uo pipefail
die() { echo "ERROR: $*" >&2; exit 1; }
CODE="${CT_CODE:-$HOME/combined-theory}"
cd "$CODE" || die "$CODE not found (unpack ct-code.tar there)"
TEAM="${ANON_TEAM:-mh}"
WORK="/scratch/$TEAM/$USER/$SLURM_JOB_ID"
mkdir -p "$WORK"/{data,tmp,hf} logs || die "cannot create $WORK"
export TMPDIR="$WORK/tmp" HF_HOME="$WORK/hf" HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 HF_DATASETS_OFFLINE=1
export GC_ASSETS="${GC_ASSETS:-$HOME/voice-anon-assets}" OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-8}"
OUT="$HOME/ct-results/c1"
mkdir -p "$OUT/features"
echo "=== ct_c1 job=$SLURM_JOB_ID node=$(hostname) $(date -Is)"
echo "    preregistration md5: $(md5sum docs/PREREGISTRATION_C1.md | cut -d' ' -f1)"
for s in dev-clean test-clean; do
  A="/data/mh/voice-anon/$s.tar.gz"
  [ -f "$A" ] || die "$A not found"
  echo "    extracting $A"; tar -xzf "$A" -C "$WORK/data" || die "extraction of $s failed"
done
PY="${CT_PYTHON:-$HOME/envs/gc-eval/bin/python}"
[ -x "$PY" ] || die "python not found: $PY"
DEV=cpu; [ -n "${CUDA_VISIBLE_DEVICES:-}" ] && DEV=cuda
echo "    python: $PY  device: $DEV"
FAILED=""
if [ ! -f "$OUT/features/dev.npz" ]; then
  "$PY" -I -u experiments/run.py extract --root "$WORK/data" --subset dev-clean --out "$OUT/features/dev.npz" --stats --device "$DEV" || FAILED="extract dev-clean"
fi
if [ -z "$FAILED" ] && [ ! -f "$OUT/features/eval.npz" ]; then
  "$PY" -I -u experiments/run.py extract --root "$WORK/data" --subset test-clean --out "$OUT/features/eval.npz" --device "$DEV" || FAILED="extract test-clean"
fi
if [ -z "$FAILED" ]; then
  "$PY" -I -u experiments/run.py analyse --dev "$OUT/features/dev.npz" --eval "$OUT/features/eval.npz" --out "$OUT/analysis" || FAILED="analyse"
fi
rm -rf "$WORK"
[ -n "$FAILED" ] && die "$FAILED failed; outputs so far in $OUT"
echo "=== done: $OUT  $(date -Is)"
exit 0
