#!/usr/bin/env bash
# Uploads an image to Salesforce Files as the logged-in user and prints its ContentDocument Id.
# Usage: scripts/demo/upload-photo.sh <file> "<Title>"   (target org: my-org)
set -euo pipefail
file="$1"; title="$2"
body="$(mktemp --suffix=.json)"
python -I -c "
import base64, json, sys
print(json.dumps({'Title': sys.argv[2], 'PathOnClient': sys.argv[1].split('/')[-1],
                  'VersionData': base64.b64encode(open(sys.argv[1], 'rb').read()).decode()}))" "$file" "$title" > "$body"
cv=$(MSYS_NO_PATHCONV=1 sf api request rest --target-org my-org "/services/data/v68.0/sobjects/ContentVersion" \
     --method POST --body "@$(cygpath -w "$body")" 2>/dev/null | python -c "import sys, json; print(json.load(sys.stdin)['id'])")
rm -f "$body"
sf data query --json --target-org my-org -q "SELECT ContentDocumentId FROM ContentVersion WHERE Id = '$cv'" 2>/dev/null \
  | python -c "import sys, json; print(json.load(sys.stdin)['result']['records'][0]['ContentDocumentId'])"
