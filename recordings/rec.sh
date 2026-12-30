#!/usr/bin/env bash
# rec.sh NAME HOST_ALIAS : record recordings/steps/NAME.sh run on HOST via ssh, render NAME.mp4.
# HOST_ALIAS is an ssh config name (or "local"). Casts land in recordings/casts, MP4s in attachments.
set -euo pipefail
cd "$(dirname "$0")"
name=$1 host=$2
mkdir -p casts
out=../content/modules/ROOT/assets/attachments/$name.mp4
if [[ $host == local ]]; then cmd="bash -c 'source demo.sh; source steps/$name.sh'"
else
  scp -F ~/.ssh/owh-guide.conf -q demo.sh "steps/$name.sh" "$host:/tmp/"
  cmd="ssh -F ~/.ssh/owh-guide.conf -t -q $host 'cd ~; source /tmp/demo.sh; source /tmp/$name.sh'"
fi
asciinema rec --overwrite -q --window-size 120x32 -c "$cmd" "casts/$name.cast"
# Scan before rendering: a recording with secret-shaped output never becomes an MP4.
./scan.sh "casts/$name.cast" || { echo "rec.sh: $name not rendered (scan failed)" >&2; exit 1; }
agg -q --idle-time-limit 2 --font-size 18 --theme monokai "casts/$name.cast" "casts/$name.gif"
ffmpeg -loglevel error -y -i "casts/$name.gif" -movflags +faststart -pix_fmt yuv420p \
  -vf 'fps=15,scale=trunc(iw/2)*2:trunc(ih/2)*2' -c:v libx264 -crf 28 "$out"
rm -f "casts/$name.gif"
ls -la "$out"
