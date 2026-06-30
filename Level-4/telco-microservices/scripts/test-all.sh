#!/usr/bin/env bash
set -euo pipefail
API="${API_BASE:-http://localhost:8080/api}"
PASS=0
FAIL=0

check() {
  local name="$1"
  shift
  if "$@"; then
    echo "✓ $name"
    PASS=$((PASS + 1))
  else
    echo "✗ $name"
    FAIL=$((FAIL + 1))
  fi
}

curl -sf "$API/health/platform" | grep -q '"status"' || { echo "Gateway not reachable at $API"; exit 1; }

check "Platform health" bash -c "curl -sf '$API/health/platform' | grep -q '\"gateway\":\"UP\"'"
check "List subscribers" bash -c "curl -sf '$API/subscribers' | grep -q '15551234001'"
check "List plans" bash -c "curl -sf '$API/plans' | grep -q 'GOLD-200'"
check "CDR stats" bash -c "curl -sf '$API/cdr/stats' | grep -q 'unrated'"
check "Daily pipeline" bash -c "curl -sf -X POST '$API/pipeline/daily' | grep -q '\"rating\"'"
check "List bills" bash -c "curl -sf '$API/billing/bills' | grep -qE 'billId|msisdn|\\[\\]'"

BILL_ID=$(curl -sf "$API/billing/bills" | python3 -c "import sys,json; b=json.load(sys.stdin); print(b[0]['billId'] if b else '')" 2>/dev/null || true)
if [[ -n "$BILL_ID" ]]; then
  check "Post payment" bash -c "curl -sf -X POST '$API/payments' -H 'Content-Type: application/json' -d '{\"billId\":\"$BILL_ID\",\"msisdn\":\"15551234001\",\"amount\":10.00,\"method\":\"CC\",\"reference\":\"TEST-001\"}' | grep -qE 'payId|billId'"
else
  echo "⊘ Post payment (skipped — no bills yet)"
fi

check "File dispute" bash -c "curl -sf -X POST '$API/disputes' -H 'Content-Type: application/json' -d '{\"billId\":\"TESTBILL001\",\"msisdn\":\"15551234001\",\"reason\":\"Test dispute\"}' | grep -qE 'reason|billId|id'"
check "CDR archive (GDG)" bash -c "curl -sf -X POST '$API/cdr/archive' | grep -q 'generation'"
check "Billing extract" bash -c "curl -sf '$API/billing/extract' | grep -qE 'bills|msisdn|\\[\\]'"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
