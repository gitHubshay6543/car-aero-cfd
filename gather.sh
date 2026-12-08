#!/bin/sh
# Merge the per-shard results of a batch into results/<batch>.tgz and commit it.
# Keeps only what's needed to read the results (logs, force histories, DONE/FAILED markers),
# and splits into results/<batch>.part-NN.tgz if it would pass GitHub's 100 MB file limit.
#   sh gather.sh <batch> <folder with the downloaded result-*/result.tgz>
set -eu
BATCH=$1; PARTS=$2
rm -rf merged slim && mkdir -p merged slim results
for f in "$PARTS"/*/result.tgz; do tar xzf "$f" -C merged; done
( cd merged && find . \( -name DONE -o -name FAILED -o -name 'log.*' -o -path '*/postProcessing/*' \) -type f ) > keep.txt
tar cf - -C merged -T keep.txt | tar xf - -C slim
echo "done: $(ls slim/*/DONE 2>/dev/null | wc -l)  failed: $(ls slim/*/FAILED 2>/dev/null | wc -l)  cases: $(ls slim | wc -l)"
rm -f "results/$BATCH.tgz" results/"$BATCH".part-*.tgz
tar czf "results/$BATCH.tgz" -C slim .
size=$(stat -c %s "results/$BATCH.tgz")
if [ "$size" -gt 90000000 ]; then
  rm "results/$BATCH.tgz"
  ls slim > cases.txt
  n=$(( size / 80000000 + 1 )); per=$(( $(wc -l < cases.txt) / n + 1 ))
  split -l "$per" -d -a 2 cases.txt chunk.
  for c in chunk.*; do tar czf "results/$BATCH.part-${c#chunk.}.tgz" -C slim -T "$c"; done
  rm -f chunk.* cases.txt
fi
ls -la results/ | grep "$BATCH"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git add results/
git commit -m "Results for batch $BATCH"
for i in 1 2 3 4 5; do
  if git pull --rebase -q && git push; then exit 0; fi
  sleep 10
done
echo "could not push the results" >&2; exit 1
