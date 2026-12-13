#!/usr/bin/env bash
# Sends the sample Vapi payloads to your n8n webhook, so you can test the
# workflow without making a phone call.
#
# Usage:
#   ./test/test-webhook.sh https://YOUR-N8N-DOMAIN/webhook/vapi-ava
#
# Use the /webhook-test/ URL instead if you clicked "Execute workflow" in n8n
# (test mode accepts one request per click).

set -euo pipefail
URL="${1:?Pass your n8n webhook URL as the first argument}"
DIR="$(cd "$(dirname "$0")" && pwd)/payloads"

for f in maintenance-urgent showing-spanish owner-message end-of-call-report; do
  echo "== $f"
  curl -sS -X POST "$URL" -H 'Content-Type: application/json' --data @"$DIR/$f.json"
  echo
done
