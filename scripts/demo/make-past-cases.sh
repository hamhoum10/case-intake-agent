#!/usr/bin/env bash
# Creates the example past cases from the uploaded photos listed in .sfdx/tmp/past-photo-ids.txt.
# Each case runs the agent's real actions: read receipt -> match product -> analyze photo -> create case.
set -uo pipefail
cd "$(dirname "$0")/../.."
source .sfdx/tmp/past-photo-ids.txt

run_case() { # receipt product photo account status priority origin
    local f=".sfdx/tmp/past-case-$3.apex"
    sed -e "s|__RECEIPT__|$1|" -e "s|__PRODUCT__|$2|" -e "s|__PHOTO__|$3|" -e "s|__ACCOUNT__|$4|" \
        -e "s|__STATUS__|$5|" -e "s|__PRIORITY__|$6|" -e "s|__ORIGIN__|$7|" scripts/demo/past-case.apex.tpl > "$f"
    echo "=== $4"
    sf apex run --json --target-org my-org --file "$f" | python -c "
import sys, json, re
d = json.load(sys.stdin); r = d.get('result') or d.get('data') or {}
if not r.get('success'): print('FAILED', r.get('compileProblem'), r.get('exceptionMessage'))
for line in re.findall(r'USER_DEBUG.*?\|DEBUG\|(.*)', r.get('logs') or ''): print(' ', line)"
}

run_case "$R2" ""                      "$H15" "Harborview Logistics (Demo)"        "Working"   "Medium" "Web"
run_case "$R3" ""                      "$B13" "Summit Data Park (Demo)"            "Closed"    "Low"    "Phone"
run_case ""    "GenWatt Diesel 200kW"  "$S16" "Riverside Medical Center (Demo)"    "Escalated" "High"   "Phone"
run_case ""    "GenWatt Propane 100kW" "$C14" "Lakeshore Cold Storage (Demo)"      "New"       "High"   "Web"
run_case ""    "GenWatt Gasoline 750kW" "$W11" "Northfield School District (Demo)" "Working"   "High"   "Email"
