#!/bin/bash
# Hercules + MVS TK5 emulator — one mainframe project at a time (separate from GnuCOBOL mfemu).
set -euo pipefail

HERC_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORKSPACE="$(cd "$HERC_ROOT/.." && pwd)"
STATE_FILE="$HERC_ROOT/.active-project"
ENV_FILE="$HERC_ROOT/.env"
COMPOSE_FILE="$HERC_ROOT/docker-compose.yml"
GNU_EMU="$WORKSPACE/mfemu.sh"

die() { echo "ERROR: $*" >&2; exit 1; }

require_docker() {
  command -v docker >/dev/null 2>&1 || die "docker not found"
  docker info >/dev/null 2>&1 || die "Docker daemon is not running"
}

stop_other_stacks() {
  echo "Stopping GnuCOBOL emulator (mainframe-emulator) if running..."
  [[ -x "$GNU_EMU" ]] && "$GNU_EMU" stop 2>/dev/null || true
  docker rm -f mainframe-emulator mainframe-emulator-batch 2>/dev/null || true
  docker rm -f payroll-web carddemo-web payroll-batch carddemo-batch 2>/dev/null || true
}

write_env() {
  local project="$1"
  python3 "$HERC_ROOT/scripts/resolve-project.py" "$project" >"$ENV_FILE"
  # shellcheck disable=SC1090
  source "$ENV_FILE"
}

ensure_data_dirs() {
  mkdir -p "$HERC_ROOT/data/tk5"/{dasd,log,printers,punchcards,config,doc}
}

tn3270_up() {
  (echo >/dev/tcp/127.0.0.1/"${MFHERC_PORT_3270:-3270}") 2>/dev/null
}

jes_ready() {
  tn3270_up
}

wait_for_jes() {
  local max="${1:-120}"
  echo "Waiting up to ${max}s for JES2 (TN3270 on :${MFHERC_PORT_3270:-3270})..."
  for i in $(seq 1 "$max"); do
    if jes_ready; then
      echo "  JES2 ready (${i}s) — allowing reader to settle..."
      sleep "${MFHERC_JES_SETTLE:-10}"
      return 0
    fi
    if [[ $((i % 15)) -eq 0 ]]; then
      echo "  still IPLing... (${i}s)"
    fi
    sleep 1
  done
  return 1
}

wait_for_mvs() {
  local max="${MFHERC_BOOT_WAIT:-180}"
  local url="http://127.0.0.1:${MFHERC_PORT_HTTP}/"
  echo "Waiting up to ${max}s for MVS TK5 to IPL (Hercules HTTP on :${MFHERC_PORT_HTTP})..."
  for i in $(seq 1 "$max"); do
    if curl -sf --max-time 2 "$url" >/dev/null 2>&1; then
      echo "  Hercules HTTP responding (${i}s)"
      wait_for_jes "$((max - i))" || {
        echo "WARN: JES2 not confirmed — wait 1–2 min before submit. Try: mfherc status" >&2
        return 0
      }
      return 0
    fi
    if [[ $((i % 15)) -eq 0 ]]; then
      echo "  still booting... (${i}s)"
    fi
    sleep 1
  done
  echo "WARN: Hercules HTTP not confirmed — MVS may still be IPLing. Try: mfherc status" >&2
  return 0
}

jcl_jobname() {
  local file="$1"
  sed -n '1s|^//\([^ ]*\).*|\1|p' "$file" | tr '[:lower:]' '[:upper:]'
}

syslog_text() {
  local lines="${1:-80}"
  curl -sf --max-time 4 "http://127.0.0.1:${MFHERC_PORT_HTTP:-8038}/cgi-bin/tasks/syslog" \
    -d "msgcount=${lines}&norefresh=1" 2>/dev/null \
    | python3 -c "import sys,re; t=sys.stdin.read(); m=re.search(r'<PRE>(.*?)</PRE>', t, re.S); print(m.group(1).replace('&lt;','<').replace('&gt;','>') if m else '', end='')"
}

job_seen_in_syslog() {
  local jobname="$1"
  local pattern="${2:-started}"
  local log
  log="$(syslog_text 120)" || return 1
  case "$pattern" in
    started) grep -q "IEF403I ${jobname} -" <<<"$log" ;;
    submitted) grep -q "HASP100 ${jobname} " <<<"$log" ;;
    *) grep -q "${jobname}" <<<"$log" ;;
  esac
}

submit_via_socket() {
  local port="$1" src="$2"
  local delay="${MFHERC_JES_DELAY:-3}"
  # macOS/BSD nc sends stdin before JES2 finishes socket negotiation unless we delay.
  (sleep "$delay"; cat "$src") | nc -w "${MFHERC_JES_NC_WAIT:-10}" 127.0.0.1 "$port"
}

submit_via_reader_file() {
  local job="$1" pch="$2"
  local http="http://127.0.0.1:${MFHERC_PORT_HTTP:-8038}/cgi-bin/tasks/syslog"
  cp -f "$pch/$job" "$pch/pch00d.txt"
  curl -sf --max-time 5 -X POST "$http" \
    --data-urlencode "command=devinit 00d" \
    -d "send=Send" -d "norefresh=1" >/dev/null
}

stage_project_jcl() {
  local src="$HERC_ROOT/data/tk5/punchcards"
  rm -f "$src"/* 2>/dev/null || true
  if [[ -d "$MFHERC_PROJECT_MOUNT/jcl" ]]; then
    cp -f "$MFHERC_PROJECT_MOUNT"/jcl/* "$src"/ 2>/dev/null || true
    echo "  Staged JCL → data/tk5/punchcards/ (submit: ./mfherc.sh submit <file.jcl>)"
  fi
}

cmd_sources() {
  local project="${1:-}"
  [[ -n "$project" ]] || die "usage: mfherc sources <project>"
  python3 - "$HERC_ROOT/registry.json" "$WORKSPACE" "$project" <<'PY'
import json, sys
from pathlib import Path
data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
workspace = Path(sys.argv[2])
pid = sys.argv[3]
p = data["projects"][pid]
root = workspace / p["context"]
print(f"Project: {p.get('displayName')} ({pid})")
print(f"Compat:  {p.get('compatibility')} — {p.get('compatibilityNote','')}")
print(f"Root:    {root}")
print(f"Hercules mount: {Path(sys.argv[1]).parent / p['projectDir']}")
print("Source paths:")
for rel in p.get("sourcePaths", []):
    matches = sorted(root.glob(rel))
    if matches:
        for m in matches[:8]:
            print(f"  {m}")
        if len(matches) > 8:
            print(f"  ... +{len(matches)-8} more")
    else:
        print(f"  (no match) {root / rel}")
PY
}

cmd_list() {
  python3 - "$HERC_ROOT/registry.json" "$STATE_FILE" <<'PY'
import json, sys
from pathlib import Path
data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
state = Path(sys.argv[2])
active = state.read_text(encoding="utf-8").strip() if state.exists() else ""
print(f"{'ID':<12} {'Compat':<10} Name")
print("-" * 62)
for pid, p in data["projects"].items():
    mark = " *" if pid == active else ""
    print(f"{pid:<12} {p.get('compatibility','?'):<10} {p.get('displayName','')}{mark}")
print()
print("Emulator:", data.get("emulator"), "+", data.get("mvsVersion"), data.get("mvsFlavor"))
print("* = last started project")
PY
}

mvs_httpd_up() {
  local port="${1:-8081}"
  curl -sf --max-time 2 "http://127.0.0.1:${port}/" >/dev/null 2>&1
}

cmd_status() {
  local active=""
  [[ -f "$STATE_FILE" ]] && active="$(cat "$STATE_FILE")"
  if docker ps --format '{{.Names}}' 2>/dev/null | grep -q '^mainframe-hercules$'; then
    [[ -f "$ENV_FILE" ]] && source "$ENV_FILE"
    local herc_ok=0 tn3270_ok=0 httpd_ok=0
    curl -sf --max-time 2 "http://127.0.0.1:${MFHERC_PORT_HTTP:-8038}/" >/dev/null 2>&1 && herc_ok=1
    (echo >/dev/tcp/127.0.0.1/"${MFHERC_PORT_3270:-3270}") 2>/dev/null && tn3270_ok=1
    mvs_httpd_up "${MFHERC_PORT_MVSHTTP:-8081}" && httpd_ok=1

    echo "Hercules MVS: RUNNING"
    echo "  Container: mainframe-hercules (TK5 / MVS 3.8j)"
    echo "  Project:   ${active:-unknown} — ${MFHERC_DISPLAY_NAME:-}"
    if [[ "$herc_ok" -eq 1 ]]; then
      echo "  Hercules:  UP  → http://localhost:${MFHERC_PORT_HTTP:-8038}"
    else
      echo "  Hercules:  booting… (retry in 1–2 min)"
    fi
    if [[ "$tn3270_ok" -eq 1 ]]; then
      echo "  TN3270:    UP  → ./mfherc.sh term  (or localhost:${MFHERC_PORT_3270:-3270})"
      if jes_ready; then
        echo "  JES2:      ready (safe to submit JCL)"
      else
        echo "  JES2:      booting… (wait before ./mfherc.sh submit)"
      fi
    else
      echo "  TN3270:    booting… (MVS may still be IPLing)"
      echo "  JES2:      not ready — submit may fail until IPL completes"
    fi
    if [[ "$httpd_ok" -eq 1 ]]; then
      echo "  MVS HTTPd: UP  → http://localhost:${MFHERC_PORT_MVSHTTP:-8081}"
    else
      echo "  MVS HTTPd: not available (optional TK5 web server — not needed for JCL/TSO)"
    fi
    echo "  TSO login: ${MFHERC_MVS_USER:-HERC01} / ${MFHERC_MVS_PASSWORD:-CUL8TR}"
    docker ps --filter name=mainframe-hercules --format '  Status:    {{.Status}}'
  else
    echo "Hercules MVS: STOPPED"
    [[ -n "$active" ]] && echo "  Last project: $active"
  fi
}

cmd_stop() {
  echo "Stopping Hercules mainframe emulator..."
  if [[ -f "$COMPOSE_FILE" && -f "$ENV_FILE" ]]; then
    docker compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" down --remove-orphans 2>/dev/null || true
  fi
  docker rm -f mainframe-hercules 2>/dev/null || true
  rm -f "$STATE_FILE"
  echo "Hercules stopped."
}

cmd_start() {
  local project="${1:-}"
  [[ -n "$project" ]] || die "usage: mfherc start <project>"
  require_docker
  write_env "$project"
  ensure_data_dirs

  echo "=== Hercules mainframe emulator ==="
  echo "  OS:       MVS 3.8j (Turnkey TK5)"
  echo "  Engine:   SDL Hercules 390"
  echo "  Project:  $MFHERC_DISPLAY_NAME ($MFHERC_PROJECT)"
  echo "  Compat:   $MFHERC_COMPAT"
  echo ""

  stop_other_stacks
  cmd_stop 2>/dev/null || true

  echo "Pulling image $MFHERC_MVS_IMAGE (first run may take several minutes)..."
  docker compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" pull mvs 2>/dev/null || true

  echo "Starting MVS TK5 container..."
  docker compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" up -d mvs

  echo "$MFHERC_PROJECT" >"$STATE_FILE"
  stage_project_jcl
  wait_for_mvs

  echo ""
  echo "Hercules MVS is starting / ready."
  echo "  TN3270:     localhost:${MFHERC_PORT_3270}   (./mfherc.sh term)"
  echo "  Hercules:   http://localhost:${MFHERC_PORT_HTTP}   (./mfherc.sh console)"
  echo "  MVS HTTPd:  http://localhost:${MFHERC_PORT_MVSHTTP} (optional — often unavailable on TK5)"
  echo "  TSO user:   ${MFHERC_MVS_USER} / ${MFHERC_MVS_PASSWORD}"
  echo "  Check:      ./mfherc.sh status"
  echo ""
  echo "  Connect terminal:  mfherc term"
  echo "  Project guide:     mainframe-hercules/projects/${MFHERC_PROJECT}/README.md"
  echo "  Stop:              mfherc stop"
}

cmd_submit() {
  local job="${1:-}"
  [[ -n "$job" ]] || die "usage: mfherc submit <jobfile.jcl>  (e.g. TELENV01.jcl)"
  if ! docker ps --format '{{.Names}}' 2>/dev/null | grep -q '^mainframe-hercules$'; then
    die "Hercules is not running. Start with: mfherc start <project>"
  fi
  [[ -f "$ENV_FILE" ]] && source "$ENV_FILE"
  local pch="$HERC_ROOT/data/tk5/punchcards"
  local src="$pch/$job"
  [[ -f "$src" ]] || die "Job not found: $src — list: ls $pch"
  docker exec mainframe-hercules test -f "/app/mvs/pch/$job" \
    || die "Job not visible in container at /app/mvs/pch/$job — restart: mfherc start <project>"

  local jobname port="${MFHERC_PORT_JESRDR:-3505}" attempt max_attempts=3
  jobname="$(jcl_jobname "$src")"
  [[ -n "$jobname" ]] || die "Could not parse job name from first line of $src"

  if ! jes_ready; then
    echo "JES2 not ready yet — waiting (submit too early is the usual cause of failures)..."
    wait_for_jes "${MFHERC_JES_WAIT:-120}" || die "JES2 not ready. Run ./mfherc.sh status and retry in 1–2 min."
  fi

  for attempt in $(seq 1 "$max_attempts"); do
    if command -v nc >/dev/null 2>&1 && nc -z -w 2 127.0.0.1 "$port" 2>/dev/null; then
      submit_via_socket "$port" "$src" || true
    else
      echo "  socket reader :$port not open — trying card reader 00d (attempt $attempt)..."
      submit_via_reader_file "$job" "$pch" || true
    fi

    local wait_s=0
    while [[ "$wait_s" -lt 12 ]]; do
      sleep 2
      wait_s=$((wait_s + 2))
      if job_seen_in_syslog "$jobname" submitted; then
        echo "Submitted $job ($jobname) via JES — job accepted"
        echo "  Verify: http://localhost:${MFHERC_PORT_HTTP:-8038}/cgi-bin/tasks/syslog"
        echo "  Or:     ./mfherc.sh status"
        return 0
      fi
    done
    echo "  attempt $attempt/$max_attempts: $jobname not seen in JES log — retrying..." >&2
    sleep 3
  done

  die "Submit failed for $jobname after $max_attempts attempts.
  Common causes:
    • MVS still IPLing — wait until './mfherc.sh status' shows 'JES2: ready'
    • Submit too soon after start — wait 2–3 min after './mfherc.sh start level4'
  Manual fallback: ./mfherc.sh console → command box:
    devinit 00d
  (after: cp $src $pch/pch00d.txt)"
}

cmd_viz() {
  local html="$WORKSPACE/Level-4/TELCO-DEMO-LEADERSHIP-VIZ.html"
  [[ -f "$html" ]] || die "Leadership viz not found: $html"
  echo "Level-4 leadership dashboard: file://$html"
  command -v open >/dev/null 2>&1 && open "$html" || echo "Open in browser: file://$html"
}

cmd_demo() {
  local project="${1:-level4}"
  local guide="$HERC_ROOT/projects/$project/DEMO.md"
  [[ -f "$guide" ]] || guide="$HERC_ROOT/projects/$project/README.md"
  echo "=== Demo guide: $project ==="
  [[ -f "$guide" ]] && cat "$guide" || die "No demo guide for '$project'"
  echo ""
  echo "Quick start:"
  echo "  ./mfherc.sh viz"
  echo "  ./mfherc.sh start $project"
  echo "  ./mfherc.sh submit TELENV01.jcl"
}

cmd_term() {
  if ! docker ps --format '{{.Names}}' | grep -q '^mainframe-hercules$'; then
    die "Hercules is not running. Start with: mfherc start <project>"
  fi
  if docker exec mainframe-hercules test -x ./tn3270 2>/dev/null; then
    echo "Opening c3270 TN3270 session (detach: Ctrl-P Ctrl-Q)..."
    docker exec -it mainframe-hercules ./tn3270
  else
    echo "Use a TN3270 client: localhost:${MFHERC_PORT_3270:-3270}"
    echo "  macOS: brew install x3270 && c3270 localhost ${MFHERC_PORT_3270:-3270}"
  fi
}

cmd_console() {
  [[ -f "$ENV_FILE" ]] && source "$ENV_FILE"
  local url="http://localhost:${MFHERC_PORT_HTTP:-8038}"
  echo "Hercules console: $url"
  command -v open >/dev/null 2>&1 && open "$url" || echo "Open in browser: $url"
}

usage() {
  cat <<EOF
Hercules MVS emulator — real mainframe OS (MVS 3.8j), separate from migration/GnuCOBOL stack

Usage:
  $(basename "$0") list                 List projects
  $(basename "$0") start <project>      Start TK5 (stops any other project)
  $(basename "$0") stop                 Stop Hercules
  $(basename "$0") status               Running project and ports
  $(basename "$0") sources <project>    Show Mac paths to COBOL/JCL source
  $(basename "$0") term                 TN3270 terminal (c3270 in container)
  $(basename "$0") console              Open Hercules HTTP console
  $(basename "$0") submit <file.jcl>    Submit staged JCL job
  $(basename "$0") viz                  Open Level-4 leadership HTML dashboard
  $(basename "$0") demo [project]       Print peer demo script (default: level4)

Projects: payroll, carddemo, telecom, level4
Switch project: just "start" the other name (one at a time).

Examples:
  $(basename "$0") start level4
  $(basename "$0") viz
  $(basename "$0") demo level4
  $(basename "$0") sources level4
  $(basename "$0") term
EOF
}

cmd="${1:-}"
shift || true
case "$cmd" in
  list|ls)       cmd_list ;;
  start|up|switch) cmd_start "$@" ;;
  stop|down)     cmd_stop ;;
  status)        cmd_status ;;
  sources|src)   cmd_sources "$@" ;;
  term|3270)     cmd_term ;;
  console|web)   cmd_console ;;
  submit|job)    cmd_submit "$@" ;;
  viz|dashboard) cmd_viz ;;
  demo)          cmd_demo "$@" ;;
  ""|-h|--help|help) usage ;;
  *) die "Unknown command: $cmd" ;;
esac
