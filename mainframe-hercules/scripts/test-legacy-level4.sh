#!/bin/bash
# Verify Level-4 legacy JCL lab jobs on Hercules TK5 (repeatable pre-demo check).
# Default: full Playbook order (16 jobs, canonical names). Use --quick for 3 core labs.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
MFHERC="$ROOT/mfherc.sh"
HTTP="${MFHERC_PORT_HTTP:-8038}"
QUICK=0
WITH_FILES=0
for arg in "$@"; do
  case "$arg" in
    --quick) QUICK=1 ;;
    --with-files) WITH_FILES=1 ;;
  esac
done

syslog_text() {
  curl -sf --max-time 4 "http://127.0.0.1:${HTTP}/cgi-bin/tasks/syslog" \
    -d "msgcount=500&norefresh=1" 2>/dev/null \
    | python3 -c "import sys,re; t=sys.stdin.read(); m=re.search(r'<PRE>(.*?)</PRE>', t, re.S); print(m.group(1).replace('&lt;','<').replace('&gt;','>') if m else '', end='')"
}

job_ended() {
  local job="$1" log
  log="$(syslog_text 100)"
  tail -35 <<<"$log" | grep -qE "HASP395 ${job}  ENDED|IEF404I ${job} - ENDED"
}

stage_jcl() {
  local src="$ROOT/mainframe-hercules/projects/level4/jcl"
  local pch="$ROOT/mainframe-hercules/data/tk5/punchcards"
  cp -f "$src"/*.jcl "$pch"/ 2>/dev/null || true
}

if [[ "$QUICK" -eq 1 ]]; then
  JOBS=(TELENV01.jcl TELVSM01-LAB.jcl TELGDG01-LAB.jcl)
  NAMES=(TELENV01 TELVSM01 TELGDG01)
else
  JOBS=(
    TELENV01.jcl
    TELVSM01-LAB.jcl TELVSM02-LAB.jcl TELVSM03-LAB.jcl TELVSM04-LAB.jcl TELVSM05-LAB.jcl
    TELDDL01-LAB.jcl
    TELCDR01-LAB.jcl TELAGG01-LAB.jcl
    TELRAT01-LAB.jcl TELBIL01-LAB.jcl TELPAY01-LAB.jcl
    TELSRT01-LAB.jcl TELAUTOM-LAB.jcl
    TELGDG01-LAB.jcl TELMTH01-LAB.jcl
  )
  NAMES=(
    TELENV01
    TELVSM01 TELVSM02 TELVSM03 TELVSM04 TELVSM05
    TELDDL01
    TELCDR01 TELAGG01
    TELRAT01 TELBIL01 TELPAY01
    TELSRT01 TELAUTOM
    TELGDG01 TELMTH01
  )
fi

echo "=== Level-4 legacy JCL verification ($([[ $QUICK -eq 1 ]] && echo quick || echo full playbook)) ==="
if ! docker ps --format '{{.Names}}' 2>/dev/null | grep -q '^mainframe-hercules$'; then
  echo "Hercules not running — starting level4..."
  "$MFHERC" start level4
else
  echo "Staging lab JCL to punchcards..."
  stage_jcl
fi

echo "Waiting for JES2..."
for i in $(seq 1 36); do
  st="$("$MFHERC" status 2>&1 || true)"
  if grep -q 'safe to submit JCL' <<<"$st"; then
    echo "$st"
    break
  fi
  [[ "$i" -eq 36 ]] && { echo "$st"; echo "JES2 not ready after 3 min" >&2; exit 1; }
  sleep 5
done

PASS=0
FAIL=0

for i in "${!JOBS[@]}"; do
  jcl="${JOBS[$i]}"
  name="${NAMES[$i]}"
  echo ""
  echo "--- [$((i + 1))/${#JOBS[@]}] Submit $jcl ($name) ---"
  if "$MFHERC" submit "$jcl"; then
    sleep 6
    if job_ended "$name"; then
      echo "PASS: $name ended (syslog)"
      PASS=$((PASS + 1))
    else
      echo "FAIL: $name submitted but not seen ENDED in syslog" >&2
      FAIL=$((FAIL + 1))
    fi
  else
    echo "FAIL: submit $jcl" >&2
    FAIL=$((FAIL + 1))
  fi
done

echo ""
echo "=== Result: $PASS passed, $FAIL failed (${#JOBS[@]} jobs) ==="
echo "Syslog: http://localhost:${HTTP}/cgi-bin/tasks/syslog"
echo ""
echo "NOTE: This script only verifies JCL on Hercules (syslog ENDED)."
echo "      It does NOT create demo-data/output/*.txt files."
echo "      For .txt pipeline outputs run:"
echo "        ./mainframe-hercules/scripts/demo-legacy-files.sh"
if [[ "$WITH_FILES" -eq 1 ]]; then
  echo ""
  echo "=== Running file lab (--with-files) ==="
  "$ROOT/mainframe-hercules/scripts/demo-legacy-files.sh"
fi
[[ "$FAIL" -eq 0 ]]
