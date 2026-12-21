#!/bin/bash
#SBATCH --job-name=ct_a1
#SBATCH --partition=normal
#SBATCH --exclude=n1,n3,n4
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=8
#SBATCH --mem=64G
#SBATCH --time=12:00:00
#SBATCH --output=logs/ct_a1_%j.out
#
# Combined theory, A1 (docs/PREREGISTRATION_A1.md): anonymised AUDIO via WavLM-Large layer 6 -> linear mechanism ->
# kNN-VC prematched HiFi-GAN; ECAPA attack and wav2vec2 WER; theory prediction from development geometry.
# GPU version (n2). CPU fallback: sbatch --nodelist=n1 --gres=gpu:0 --exclude= --cpus-per-task=32 --time=30:00:00 ...
#   Reads /data/mh/voice-anon/{dev,test}-clean.tar.gz (read only), models from ~/voice-anon-assets (knnvc/,
#   spkrec-ecapa-voxceleb/, wav2vec2-base-960h/). Writes ~/ct-results/a1/. Nothing is downloaded.
#   cd ~/combined-theory && sbatch cluster/ct_a1.sbatch
set -uo pipefail
die() { echo "ERROR: $*" >&2; exit 1; }
CODE="${CT_CODE:-$HOME/combined-theory}"
cd "$CODE" || die "$CODE not found"
TEAM="${ANON_TEAM:-mh}"
WORK="/scratch/$TEAM/$USER/$SLURM_JOB_ID"
mkdir -p "$WORK"/{data,tmp,hf} logs || die "cannot create $WORK"
export TMPDIR="$WORK/tmp" HF_HOME="$WORK/hf" HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 HF_DATASETS_OFFLINE=1
export GC_ASSETS="${GC_ASSETS:-$HOME/voice-anon-assets}" CT_KNNVC="${CT_KNNVC:-$HOME/voice-anon-assets/knnvc}"
export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-8}"
OUT="$HOME/ct-results/a1"
for f in "$CT_KNNVC/WavLM-Large.pt" "$CT_KNNVC/prematch_g_02500000.pt" "$GC_ASSETS/spkrec-ecapa-voxceleb" "$GC_ASSETS/wav2vec2-base-960h"; do
  [ -e "$f" ] || die "$f not found"
done
ls -d "$CT_KNNVC"/src/knn-vc-* >/dev/null 2>&1 || die "$CT_KNNVC/src/knn-vc-* not found"
echo "=== ct_a1 job=$SLURM_JOB_ID node=$(hostname) $(date -Is)"
echo "    preregistration md5: $(md5sum docs/PREREGISTRATION_A1.md | cut -d' ' -f1)"
for s in dev-clean test-clean; do
  A="/data/mh/voice-anon/$s.tar.gz"
  [ -f "$A" ] || die "$A not found"
  echo "    extracting $A"; tar -xzf "$A" -C "$WORK/data" || die "extraction of $s failed"
done
PY="${CT_PYTHON:-$HOME/envs/gc-eval/bin/python}"
[ -x "$PY" ] || die "python not found: $PY"
DEV=cpu; [ -n "${CUDA_VISIBLE_DEVICES:-}" ] && DEV=cuda
echo "    python: $PY  device: $DEV"
"$PY" -I -u experiments/run.py audio --root "$WORK/data" --out "$OUT" --device "$DEV"
RC=$?
rm -rf "$WORK"
[ $RC -ne 0 ] && die "A1 failed (exit $RC); outputs so far in $OUT"
echo "=== done: $OUT  $(date -Is)"
exit 0
