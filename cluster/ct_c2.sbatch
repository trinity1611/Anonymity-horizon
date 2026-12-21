#!/bin/bash
#SBATCH --job-name=ct_c2
#SBATCH --partition=normal
#SBATCH --nodelist=n1
#SBATCH --cpus-per-task=16
#SBATCH --mem=64G
#SBATCH --time=12:00:00
#SBATCH --output=logs/ct_c2_%j.out
#
# Combined theory, experiment C2 (docs/PREREGISTRATION_C2.md): confirmatory test of log N_c = I + c with c fixed from
# C1, on new speakers (Amendment 1: development = dev-other, evaluation = test-other). n1 CPU. Reads
# /data/mh/voice-anon/{dev,test}-other.tar.gz (read only, extracted to scratch). Models from ~/voice-anon-assets; Python from ~/envs/gc-eval. Nothing is downloaded.
# Results: ~/ct-results/c2/   (features/ is reused on rerun; analysis/ must not exist yet)
#   cd ~/combined-theory && sbatch cluster/ct_c2.sbatch
set -uo pipefail
die() { echo "ERROR: $*" >&2; exit 1; }
CODE="${CT_CODE:-$HOME/combined-theory}"
cd "$CODE" || die "$CODE not found"
TEAM="${ANON_TEAM:-mh}"
WORK="/scratch/$TEAM/$USER/$SLURM_JOB_ID"
mkdir -p "$WORK"/{data,tmp,hf} logs || die "cannot create $WORK"
export TMPDIR="$WORK/tmp" HF_HOME="$WORK/hf" HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 HF_DATASETS_OFFLINE=1
export GC_ASSETS="${GC_ASSETS:-$HOME/voice-anon-assets}" OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-16}"
OUT="$HOME/ct-results/c2"
mkdir -p "$OUT/features"
echo "=== ct_c2 job=$SLURM_JOB_ID node=$(hostname) $(date -Is)"
echo "    preregistration md5: $(md5sum docs/PREREGISTRATION_C2.md | cut -d' ' -f1)"
for s in dev-other test-other; do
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
  "$PY" -I -u experiments/run.py extract --root "$WORK/data" --subset dev-other --out "$OUT/features/dev.npz" --stats --device "$DEV" || FAILED="extract dev-other"
fi
if [ -z "$FAILED" ] && [ ! -f "$OUT/features/eval.npz" ]; then
  "$PY" -I -u experiments/run.py extract --root "$WORK/data" --subset test-other --out "$OUT/features/eval.npz" --device "$DEV" || FAILED="extract test-other"
fi
if [ -z "$FAILED" ]; then
  "$PY" -I -u experiments/run.py analyse --c2 --dev "$OUT/features/dev.npz" --eval "$OUT/features/eval.npz" --out "$OUT/analysis" || FAILED="analyse"
fi
rm -rf "$WORK"
[ -n "$FAILED" ] && die "$FAILED failed; outputs so far in $OUT"
echo "=== done: $OUT  $(date -Is)"
exit 0
