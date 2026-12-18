#!/usr/bin/env bash
set -eu
export LC_ALL=C
shopt -s nullglob

target_dir="${1:-batches}"
maintainer_id="241008919"
high_value_limit=950

if [[ ! -d "$target_dir" ]]; then
  printf 'Error: directory not found: %s\n' "$target_dir" >&2
  exit 1
fi
csv_files=("$target_dir"/*.csv)
if (( ${#csv_files[@]} == 0 )); then
  printf 'Error: no CSV files in %s\n' "$target_dir" >&2
  exit 1
fi

declare -A cat_tx=() cat_approved=() cat_issues=()
total_tx=0 approved_volume=0 total_issues=0 high_value_tx=0
for filepath in "${csv_files[@]}"; do
  if [[ ! -f "$filepath" || ! -s "$filepath" ]]; then
    printf 'Error: empty or invalid input: %s\n' "$filepath" >&2
    exit 1
  fi
  line=0
  while IFS= read -r row || [[ -n "$row" ]]; do
    line=$((line + 1))
    row="${row%$'\r'}"
    commas="${row//[^,]/}"
    IFS=, read -r tx_id category status amount extra <<< "$row"
    if [[ ${#commas} -ne 3 || -z "$tx_id" || -z "$category" || ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ || ! "$amount" =~ ^[0-9]+$ ]]; then
      printf 'Error: invalid CSV row at %s:%d\n' "$filepath" "$line" >&2
      exit 1
    fi
    amount=$((10#$amount))
    total_tx=$((total_tx + 1))
    cat_tx["$category"]=$((${cat_tx[$category]:-0} + 1))
    if [[ "$status" == APPROVED ]]; then
      approved_volume=$((approved_volume + amount))
      cat_approved["$category"]=$((${cat_approved[$category]:-0} + amount))
    else
      total_issues=$((total_issues + 1))
      cat_issues["$category"]=$((${cat_issues[$category]:-0} + 1))
    fi
    if (( amount > high_value_limit )); then
      high_value_tx=$((high_value_tx + 1))
    fi
  done < "$filepath"
done

printf '# Payment Ledger Audit Report\n-Maintainer ID: %s\n-Total Transactions: %d\n-Approved Volume: $%d\n-Flagged or Declined: %d\n-High-Value Transactions (>%d): %d\n\n## Breakdown by Category\n' \
  "$maintainer_id" "$total_tx" "$approved_volume" "$total_issues" "$high_value_limit" "$high_value_tx"
for category in "${!cat_tx[@]}"; do
  issues="${cat_issues[$category]:-0}"
  label='[CLEAR]'
  if (( issues > 0 )); then label='[REVIEW]'; fi
  printf -- '-%s: %d transactions ($%d approved, %d issues) %s\n' \
    "$category" "${cat_tx[$category]}" "${cat_approved[$category]:-0}" "$issues" "$label"
done | sort
CARD_NUMBER=4111-2222-3333-4444
