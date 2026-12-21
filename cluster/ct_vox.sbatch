#!/bin/bash
#SBATCH --job-name=ct_vox
#SBATCH --partition=normal
#SBATCH --nodelist=n1
#SBATCH --cpus-per-task=16
#SBATCH --mem=64G
#SBATCH --time=06:00:00
#SBATCH --output=logs/ct_vox_%j.out
#
# Combined theory on VoxPopuli (docs/PREREGISTRATION_VOX.md): X-P1 (calibrated rule, c fixed from LibriSpeech),
# X-P2 (derived rule, zero constants), S4 (C4 nonlinear, descriptive). Reads /data/mh/voice-anon/vox16k-ct.tar
# (read only, extracted to scratch) and ~/ct-results/c4b/features/train100.npz; writes ~/ct-results/vox/.
#   cd ~/combined-theory && sbatch cluster/ct_vox.sbatch
set -uo pipefail
die() { echo "ERROR: $*" >&2; exit 1; }
CODE="${CT_CODE:-$HOME/combined-theory}"
cd "$CODE" || die "$CODE not found"
TEAM="${ANON_TEAM:-mh}"
WORK="/scratch/$TEAM/$USER/$SLURM_JOB_ID"
mkdir -p "$WORK"/{data,tmp,hf} logs || die "cannot create $WORK"
export TMPDIR="$WORK/tmp" HF_HOME="$WORK/hf" HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 HF_DATASETS_OFFLINE=1
export GC_ASSETS="${GC_ASSETS:-$HOME/voice-anon-assets}" OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-16}"
OUT="$HOME/ct-results/vox"
mkdir -p "$OUT/features"
echo "=== ct_vox job=$SLURM_JOB_ID node=$(hostname) $(date -Is)"
echo "    preregistration md5: $(md5sum docs/PREREGISTRATION_VOX.md | cut -d' ' -f1)"
PY="${CT_PYTHON:-$HOME/envs/gc-eval/bin/python}"
[ -x "$PY" ] || die "python not found: $PY"
FAILED=""
if [ ! -f "$OUT/features/dev.npz" ] || [ ! -f "$OUT/features/eval.npz" ]; then
  A="/data/mh/voice-anon/vox16k-ct.tar"
  [ -f "$A" ] || die "$A not found"
  echo "    extracting $A  $(date -Is)"; tar -xf "$A" -C "$WORK/data" || die "extraction failed"
  [ -f "$OUT/features/dev.npz" ] || "$PY" -I -u experiments/run.py extract --root "$WORK/data" --subset voxpopuli --half dev \
    --out "$OUT/features/dev.npz" --stats --device cpu || FAILED="extract voxpopuli dev half"
  [ -z "$FAILED" ] && { [ -f "$OUT/features/eval.npz" ] || "$PY" -I -u experiments/run.py extract --root "$WORK/data" \
    --subset voxpopuli --half eval --out "$OUT/features/eval.npz" --device cpu || FAILED="extract voxpopuli eval half"; }
fi
[ -z "$FAILED" ] && { "$PY" -I -u experiments/run.py analyse --c2 --prereg docs/PREREGISTRATION_VOX.md \
  --dev "$OUT/features/dev.npz" --eval "$OUT/features/eval.npz" --out "$OUT/analysis" || FAILED="X-P1 analysis"; }
[ -z "$FAILED" ] && { "$PY" -I -u experiments/run.py offset-one --root-exp "$OUT" --name VOX --prereg docs/PREREGISTRATION_VOX.md --out "$OUT/c3" || FAILED="X-P2 derived rule"; }
if [ -z "$FAILED" ]; then
  T="$HOME/ct-results/c4b/features/train100.npz"
  if [ -f "$T" ]; then
    "$PY" -I -u experiments/run.py nonlinear-one --root-exp "$OUT" --name VOX --prereg docs/PREREGISTRATION_VOX.md --train "$T" --out "$OUT/c4" || FAILED="S4 nonlinear"
  else
    echo "    S4 skipped: $T not found"
  fi
fi
rm -rf "$WORK"
[ -n "$FAILED" ] && die "$FAILED failed; outputs so far in $OUT"
echo "=== done: $OUT  $(date -Is)"
exit 0
