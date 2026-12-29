#!/usr/bin/env bash
# check-commands.sh: every rendered role="execute" block must be valid bash as the reader copies it.
# Reads www/ (run `npm run build` first). Catches broken quoting and leftover AsciiDoc escapes.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 - <<'EOF'
import glob, html, re, subprocess, sys
bad = n = 0
for f in sorted(glob.glob("www/modules/*.html")):
    for m in re.finditer(r'<div class="listingblock execute">.*?<code[^>]*>(.*?)</code>', open(f).read(), re.S):
        cmd = html.unescape(re.sub(r"<[^>]+>", "", m.group(1)))
        n += 1
        problems = []
        if "\\{" in cmd: problems.append("leftover \\{ escape")
        if "REDACTED" in cmd: problems.append("literal REDACTED")
        r = subprocess.run(["bash", "-n"], input=cmd, text=True, capture_output=True)
        if r.returncode: problems.append(r.stderr.strip())
        if problems:
            bad += 1
            print(f"{f}: {problems}\n{cmd[:300]}\n", file=sys.stderr)
print(f"{n} execute blocks checked, {bad} bad")
sys.exit(1 if bad or n == 0 else 0)
EOF
