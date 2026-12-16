#!/usr/bin/env bash
set -u
export LC_ALL=C
shopt -s nullglob
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
failures=0

fail() { printf '[FAIL] %s\n' "$1" >&2; failures=$((failures + 1)); }

check_structure() {
  local dir before=$failures
  for dir in batches scripts tests/sample_batches; do
    [[ -d "$dir" ]] || fail "Missing directory: $dir"
  done
  [[ -f tests/expected_output.txt ]] || fail 'Missing tests/expected_output.txt'
  if (( failures == before )); then echo '[PASS] Structure'; fi
}

check_scripts() {
  local script first before=$failures
  local -a scripts=(scripts/*.sh)
  if (( ${#scripts[@]} == 0 )); then fail 'No Bash scripts found'; return; fi
  for script in "${scripts[@]}"; do
    first=''; IFS= read -r first < "$script" || :
    [[ "$first" == '#!/usr/bin/env bash' || "$first" == '#!/bin/bash' ]] || fail "Invalid shebang: $script"
    [[ -x "$script" ]] || fail "Not executable: $script"
    bash -n "$script" || fail "Bash syntax error: $script"
  done
  if (( failures == before )); then echo '[PASS] Bash hygiene and syntax'; fi
}

check_secrets() {
  local matches status
  matches=$(grep -rnEo --exclude='check_ledger.sh' 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/)
  status=$?
  case "$status" in
    0) fail 'Forbidden credential marker detected (values omitted)'; printf '%s\n' "$matches" >&2 ;;
    1) echo '[PASS] Secret scan' ;;
    *) fail 'Secret scan could not read the inputs' ;;
  esac
}

check_batches() {
  local file row tx_id category status amount extra commas line before=$failures
  local -a batches=(batches/*.csv)
  if (( ${#batches[@]} == 0 )); then fail 'No batch CSV files found'; return; fi
  for file in "${batches[@]}"; do
    if [[ ! -f "$file" || ! -s "$file" ]]; then fail "Empty or invalid batch: $file"; continue; fi
    line=0
    while IFS= read -r row || [[ -n "$row" ]]; do
      line=$((line + 1))
      row="${row%$'\r'}"
      commas="${row//[^,]/}"
      IFS=, read -r tx_id category status amount extra <<< "$row"
      if [[ ${#commas} -ne 3 || -z "$tx_id" || -z "$category" || ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ || ! "$amount" =~ ^[0-9]+$ ]]; then
        fail "Invalid CSV row: $file:$line (expected four fields, valid status and integer amount)"
      fi
    done < "$file"
  done
  if (( failures == before )); then echo '[PASS] Batch CSV schema'; fi
}

check_functional_test() {
  local tmp
  tmp=$(mktemp) || { fail 'Could not create report test file'; return; }
  if bash scripts/generate_ledger.sh tests/sample_batches > "$tmp" && diff -u "$tmp" tests/expected_output.txt; then
    echo '[PASS] Functional test (exact report match)'
  else
    fail 'Sample report differs from expected output or could not be generated'
  fi
  rm -f -- "$tmp"
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test
if (( failures == 0 )); then
  echo 'RESULT: ALL CHECKS PASSED!'
  exit 0
fi
printf 'RESULT: %d CHECK(S) FAILED!\n' "$failures" >&2
exit 1
