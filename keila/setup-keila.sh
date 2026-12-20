#!/bin/bash
# Sets up Keila for the n8n workflow cta-guia-onboarding.
# Needs KEILA_URL (https://keila.example.com) and KEILA_FORM_IDS ("nfrm_es nfrm_en"); the key comes from
# KEILA_API_KEY (read -rs KEILA_API_KEY && export KEILA_API_KEY) or from keila/.env.
#   bash setup-keila.sh senders        -> id, name and email of each sender
#   bash setup-keila.sh fields         -> declares origen and lang on the CTA forms
#   bash setup-keila.sh templates      -> creates the es/en HTML templates and prints their ids
#   bash setup-keila.sh test EMAIL es  -> test contact as if it came from the CTA, prints its id
# Output: only the result. Errors: exit code (2 usage, 3 placeholders left, 4 unsafe .env, other: curl/jq); Keila's reply to a rejected request goes to stderr.
set -euo pipefail
cd "$(dirname "$0")"
# .env is read, never sourced, and only if it is yours and nobody else can read it (600 or 400).
if [ -z "${KEILA_API_KEY:-}" ] && [ -f .env ]; then
  { [ -O .env ] && [[ $(stat -c %a .env) =~ ^[46]00$ ]]; } || exit 4
  KEILA_API_KEY=$(sed -n 's/^KEILA_API_KEY=//p' .env | head -n1 | tr -d '\r')
fi
: "${KEILA_API_KEY:?}" "${KEILA_URL:?}"
K=$KEILA_URL/api/v1

api() {
  local o
  # Header from a file descriptor: the key never shows up in curl's argv (ps, /proc).
  o=$(curl -sS --fail-with-body --max-time 30 -H @<(printf 'Authorization: Bearer %s\n' "$KEILA_API_KEY") -H 'Content-Type: application/json' "$@") ||
    { printf '%s\n' "$o" >&2; return 1; }
  printf '%s\n' "$o"
}

case "${1:-}" in
senders)
  api "$K/senders" | jq -r '.data[] | "\(.id)\t\(.name)\t\(.from_email)"'
  ;;
fields)
  : "${KEILA_FORM_IDS:?}"
  for f in $KEILA_FORM_IDS; do
    [[ $f =~ ^[A-Za-z0-9_]+$ ]] || exit 2
    api "$K/forms/$f" |
      jq '{data: {fields: (
            [.data.fields[] | select(.key != "origen" and .key != "lang")
              | {field, key, type, cast, required, label, placeholder, description, allowed_values}
              | with_entries(select(.value != null))]
            + [{field: "data", key: "origen", type: "string", cast: true, required: false, label: "origen"},
               {field: "data", key: "lang", type: "enum", cast: true, required: false, label: "lang",
                allowed_values: [{label: "es", value: "es"}, {label: "en", value: "en"}]}]
          )}}' |
      api -X PATCH "$K/forms/$f" --data @- |
      jq -r --arg f "$f" '"\($f)\t" + ([.data.fields[] | .key // .field] | join(","))'
  done
  ;;
templates)
  if grep -q '\[\[' email-es.html email-en.html; then exit 3; fi
  for l in es en; do
    jq -n --rawfile h "email-$l.html" --arg n "cta-guia-$l" '{data: {name: $n, type: "html", html_body: $h}}' |
      api -X POST "$K/templates" --data @- |
      jq -r --arg l "$l" '"\($l)\t\(.data.id)"'
  done
  ;;
test)
  [ $# -eq 3 ] && { [ "$3" = es ] || [ "$3" = en ]; } || exit 2
  jq -n --arg e "$2" --arg l "$3" '{data: {email: $e, data: {origen: "cta-guia", lang: $l}}}' |
    api -X POST "$K/contacts" --data @- |
    jq -r '.data.id'
  ;;
*)
  exit 2
  ;;
esac
