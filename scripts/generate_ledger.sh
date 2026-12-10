#!/usr/bin/env bash
CARD_NUMBER=4111-2222-3333-4444
set -euo pipefail

target_dir="${1:-batches}"
maintainer_id="241009244"
high_value_limit=700

total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0

declare -A cat_tx
declare -A cat_approved
declare -A cat_issues

# Check directory
if [[ ! -d "$target_dir" ]]; then
    echo "Error: Directory does not exist." >&2
    exit 1
fi

# Get CSV files
shopt -s nullglob
csv_files=("$target_dir"/*.csv)

if (( ${#csv_files[@]} == 0 )); then
    echo "Error: No CSV files found." >&2
    exit 1
fi

# Process CSV files
for filepath in "${csv_files[@]}"; do

    while IFS=, read -r tx_id category status amount; do

        [[ -z "$tx_id" ]] && continue

        ((total_tx += 1))

        current_count="${cat_tx[$category]:-0}"
        cat_tx["$category"]=$((current_count + 1))

        if [[ "$status" == "APPROVED" ]]; then

            ((approved_volume += amount))

            current_approved="${cat_approved[$category]:-0}"
            cat_approved["$category"]=$((current_approved + amount))

        elif [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then

            ((total_issues += 1))

            current_issues="${cat_issues[$category]:-0}"
            cat_issues["$category"]=$((current_issues + 1))

        fi

        if (( amount > high_value_limit )); then
            ((high_value_tx += 1))
        fi

    done < "$filepath"

done

# Generate Markdown report
{
    echo "# Payment Ledger Audit Report"
    echo "-Maintainer ID: $maintainer_id"
    echo "-Total Transactions: $total_tx"
    echo "-Approved Volume: \$$approved_volume"
    echo "-Flagged or Declined: $total_issues"
    echo "-High-Value Transactions (>$high_value_limit): $high_value_tx"
    echo
    echo "## Breakdown by Category"

    for category in "${!cat_tx[@]}"; do

        count="${cat_tx[$category]}"
        approved="${cat_approved[$category]:-0}"
        issues="${cat_issues[$category]:-0}"

        if (( issues > 0 )); then
            category_status="REVIEW"
        else
            category_status="CLEAR"
        fi

        echo "-$category: $count transactions (\$$approved approved, $issues issues) [$category_status]"

    done | sort

} > REPORT.md

cat REPORT.md

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    cat REPORT.md >> "$GITHUB_STEP_SUMMARY"
fi
