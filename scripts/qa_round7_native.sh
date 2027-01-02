#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "${ROOT}/bin" "${ROOT}/docs/qa/native"
OUT="${ROOT}/bin/fivek-qa-visual"
cd "${ROOT}"

build_one() {
  local scale="$1"
  local state="$2"
  odin build src/main.odin -file -out:"${OUT}" \
    -define:QA_VISUAL=true \
    -define:QA_TEXT_SCALE="${scale}" \
    -define:START_STATE="${state}" \
    -define:DEBUG=true
}

run_shot() {
  local scale="$1"
  local state="$2"
  if [[ "${state}" == "title" && -f "${ROOT}/save_autotest.bin" ]]; then
    cp -f "${ROOT}/save_autotest.bin" "${ROOT}/save_fivek.bin"
  fi
  build_one "${scale}" "${state}"
  if command -v xvfb-run >/dev/null 2>&1; then
    xvfb-run -a -s "-screen 0 960x540x24" timeout 15 "${OUT}" || true
  else
    timeout 15 "${OUT}" || true
  fi
}

for scale in 1.0 1.25 1.5; do
  for state in disclaimer title tutorial settings; do
    run_shot "${scale}" "${state}"
  done
done

echo "Native QA shots in ${ROOT}/docs/qa/native"