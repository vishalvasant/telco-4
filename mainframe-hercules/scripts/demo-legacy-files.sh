#!/bin/bash
# Level-4 legacy file lab — simulates COBOL pipeline using .txt files (demo visibility).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DATA="$ROOT/mainframe-hercules/projects/level4/demo-data"
IN="$DATA/input"
OUT="$DATA/output"
WITH_HERC=0
[[ "${1:-}" == "--with-hercules" ]] && WITH_HERC=1

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$OUT/run.log"; }

mkdir -p "$OUT"
: > "$OUT/run.log"

log "=== Level-4 legacy file lab ==="
log "This script writes .txt files under demo-data/output/ (not Hercules JCL)."
log "Input:  $IN"
log "Output: $OUT"
if [[ ! -d "$IN" ]] || [[ ! -f "$IN/cdr_input.txt" ]]; then
  echo "ERROR: Missing input files in $IN" >&2
  echo "       Expected: subscribers.txt, cdr_input.txt, plans.txt" >&2
  exit 1
fi

if [[ "$WITH_HERC" -eq 1 ]]; then
  log "STEP TELENV01 — Hercules JCL labs..."
  if "$ROOT/mainframe-hercules/scripts/test-legacy-level4.sh" --quick >>"$OUT/run.log" 2>&1; then
    log "  Hercules quick test: PASS"
  else
    log "  Hercules quick test: FAIL — continuing file lab"
  fi
fi

# --- TELCDR01 ---
log "STEP TELCDR01 — CDR load (TELDAY01 STEP010)"
grep -v '^#' "$IN/subscribers.txt" | awk -F'|' 'NF>=5 {print $1}' | sort -u > "$OUT/_subs.txt"
echo "# seq|msisdn|type|date|duration_secs|rated_flag" > "$OUT/cdr_rated.txt"
echo "# seq|msisdn|error_reason" > "$OUT/cdr_errors.txt"
rated=0
errors=0
while IFS='|' read -r seq msisdn type date dur notes; do
  [[ -z "$seq" || "$seq" =~ ^# ]] && continue
  if ! grep -qx "$msisdn" "$OUT/_subs.txt" 2>/dev/null; then
    echo "$seq|$msisdn|UNKNOWN_SUBSCRIBER" >> "$OUT/cdr_errors.txt"
    errors=$((errors + 1))
    continue
  fi
  case "$type" in VO|DA|SM|RV|RD|IV) ;; *)
    echo "$seq|$msisdn|INVALID_TYPE:$type" >> "$OUT/cdr_errors.txt"
    errors=$((errors + 1))
    continue ;;
  esac
  echo "$seq|$msisdn|$type|$date|$dur|N" >> "$OUT/cdr_rated.txt"
  rated=$((rated + 1))
done < "$IN/cdr_input.txt"
log "  CDR rated: $rated  errors: $errors"

# --- TELAGG01 ---
log "STEP TELAGG01 — usage aggregation"
echo "# msisdn|voice_secs|data_sessions|cdr_count" > "$OUT/usage_agg.txt"
awk -F'|' '/^#/ || NF<5 { next }
  { msisdn=$2; type=$3; dur=$5+0; v[msisdn]+=(type=="VO"?dur:0); d[msisdn]+=(type=="DA"?1:0); c[msisdn]++ }
  END { for (m in c) printf "%s|%d|%d|%d\n", m, v[m]+0, d[m]+0, c[m] }' \
  "$OUT/cdr_rated.txt" | sort >> "$OUT/usage_agg.txt"

# --- TELRAT01 ---
log "STEP TELRAT01 — rating"
echo "# msisdn|plan|voice_secs|voice_charge|data_charge|monthly_fee|total_rated" > "$OUT/rated_output.txt"
awk -F'|' -v plans="$IN/plans.txt" -v subs="$IN/subscribers.txt" '
  BEGIN {
    while ((getline < plans) > 0) { if ($0 ~ /^#/ || NF < 4) continue; fee[$1]=$2; vr[$1]=$3; dr[$1]=$4 }
    close(plans)
    while ((getline < subs) > 0) { if ($0 ~ /^#/ || NF < 5) continue; splan[$1]=$5 }
    close(subs)
  }
  /^[^#]/ && NF >= 4 {
    m=$1; vs=$2+0; ds=$3+0
    p=splan[m]; if (p=="") p="BASIC-00"
    f=fee[p]+0; v=vr[p]+0; d=dr[p]+0
    if (p=="ENT-UNLT") { vc=0; dc=0 } else { vc=(vs/60)*v; dc=ds*50*d }
    tot=vc+dc+f
    printf "%s|%s|%d|%.2f|%.2f|%.2f|%.2f\n", m, p, vs, vc, dc, f, tot
  }
' "$OUT/usage_agg.txt" >> "$OUT/rated_output.txt"

# --- TELBIL01 ---
log "STEP TELBIL01 — bill finalization"
echo "# bill_id|msisdn|account|period|status|total|amount_due" > "$OUT/bills.txt"
awk -F'|' -v subs="$IN/subscribers.txt" '
  BEGIN {
    while ((getline < subs) > 0) { if ($0 ~ /^#/ || NF < 2) continue; acct[$1]=$2 }
    close(subs)
  }
  /^[^#]/ && NF >= 7 {
    n++; id=sprintf("BILL%08d", 999+n)
    printf "%s|%s|%s|202606|OP|%.2f|%.2f\n", id, $1, acct[$1], $7+0, $7+0
  }
' "$OUT/rated_output.txt" >> "$OUT/bills.txt"

# --- TELPAY01 ---
log "STEP TELPAY01 — payment posting"
echo "# payment_id|bill_id|msisdn|amount|method|new_amount_due" > "$OUT/payments.txt"
first=$(grep -v '^#' "$OUT/bills.txt" | /usr/bin/head -1 || true)
if [[ -z "$first" ]]; then
  log "  No bills to pay (skipped)"
else
  bill_id=$(echo "$first" | cut -d'|' -f1)
  msisdn=$(echo "$first" | cut -d'|' -f2)
  acct=$(echo "$first" | cut -d'|' -f3)
  period=$(echo "$first" | cut -d'|' -f4)
  total=$(echo "$first" | cut -d'|' -f6)
  due=$(echo "$first" | cut -d'|' -f7)
  pay=$(awk "BEGIN {printf \"%.2f\", $due * 0.5}")
  newdue=$(awk "BEGIN {printf \"%.2f\", $due - $pay}")
  echo "PAY000001|$bill_id|$msisdn|$pay|CC|$newdue" >> "$OUT/payments.txt"
  grep -v "^$bill_id|" "$OUT/bills.txt" | grep -v '^#' > "$OUT/_bills.tmp" || true
  echo "# bill_id|msisdn|account|period|status|total|amount_due" > "$OUT/bills.txt"
  cat "$OUT/_bills.tmp" >> "$OUT/bills.txt"
  echo "$bill_id|$msisdn|$acct|$period|PT|$total|$newdue" >> "$OUT/bills.txt"
  rm -f "$OUT/_bills.tmp"
  log "  Bill $bill_id: amount_due $due -> $newdue"
fi

# --- TELGDG01 ---
log "STEP TELGDG01 — archive generation +1"
cp -f "$OUT/cdr_rated.txt" "$OUT/archive_cdr_gen001.txt"
rm -f "$OUT/_subs.txt"

log "=== File lab complete ==="
echo ""
echo "Outputs in $OUT:"
ls -1 "$OUT"/*.txt
echo ""
echo "Sample — rated CDRs:"
grep -v '^#' "$OUT/cdr_rated.txt" | /usr/bin/head -5
echo ""
echo "Sample — bills (note PT status / reduced amount_due after payment):"
grep -v '^#' "$OUT/bills.txt"
