#!/usr/bin/env bash
# Smoke test des routes utilisées par Siamois-Mobile contre mom.fr.
# Usage: SIAMOIS_EMAIL=… SIAMOIS_PASSWORD=… ./scripts/verify_mom_api.sh

set -euo pipefail
BASE="${SIAMOIS_BASE_URL:-https://siamois2.mom.fr/siamois2}"
EMAIL="${SIAMOIS_EMAIL:-}"
PASS="${SIAMOIS_PASSWORD:-}"

if [[ -z "$EMAIL" || -z "$PASS" ]]; then
  echo "Définir SIAMOIS_EMAIL et SIAMOIS_PASSWORD." >&2
  exit 1
fi

TOKEN=$(curl -sS -X POST "$BASE/api/v1/auth/login" \
  -H "Content-Type: application/json" \
  -d "$(printf '{"email":"%s","password":"%s"}' "$EMAIL" "$PASS")" \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['accessToken'])")

ORG=$(curl -sS -H "Authorization: Bearer $TOKEN" \
  "$BASE/api/v1/organizations?offset=0&limit=1" \
  | python3 -c "import sys,json; d=json.load(sys.stdin).get('data') or []; print(d[0]['id'] if d else '')")

PROJ=$(curl -sS -H "Authorization: Bearer $TOKEN" \
  "$BASE/api/v1/projects?organizationId=$ORG&offset=0&limit=1&sort=name:asc" \
  | python3 -c "import sys,json; d=json.load(sys.stdin).get('data') or []; print(d[0]['id'] if d else '')")

check() {
  local path="$1"
  local code
  code=$(curl -sS -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $TOKEN" \
    -H "Accept: application/json" "$BASE$path")
  if [[ "$code" == "200" ]]; then
    echo "OK  $path"
  else
    echo "!! $code $path"
    return 1
  fi
}

check "/api/v1/organizations/$ORG/project-types"
check "/api/v1/vocabularies?organizationId=$ORG"
check "/api/v1/documents/form?organizationId=$ORG"
check "/api/v1/places/autocomplete?organizationId=$ORG&q=a&limit=3"
check "/api/v1/projects?organizationId=$ORG&offset=0&limit=3"
if [[ -n "$PROJ" ]]; then
  check "/api/v1/projects/$PROJ"
  check "/api/v1/projects/$PROJ/recording-unit-types?offset=0&limit=5"
  check "/api/v1/projects/$PROJ/find-types?offset=0&limit=5"
  check "/api/v1/projects/$PROJ/documents"
fi

echo "Vérification terminée (org=$ORG project=$PROJ)."