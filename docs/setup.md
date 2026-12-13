# Setup guide

About 30 minutes from zero to a working phone receptionist.

## What you need

| Service | Used for | Cost to start |
| --- | --- | --- |
| [Vapi](https://vapi.ai) | Live voice: speech-to-text, GPT-4.1, voice, phone number | Free trial credits |
| [n8n](https://n8n.io) | Back office: tickets, bookings, messages, call logs, alerts | Free if self-hosted |
| Google Sheets | The office's log of tickets, showings, messages and calls | Free |
| Gmail | Emergency alerts and call summaries | Free |
| A public HTTPS URL for n8n | So Vapi can reach the webhook | VPS, or a free Cloudflare tunnel for testing |

## 1. Import the n8n workflow

1. In n8n: **Workflows → Import from File** → `workflows/ava-voice-receptionist.json`.
2. The webhook path is `vapi-ava`. Your production URL will be `https://YOUR-N8N-DOMAIN/webhook/vapi-ava`.

## 2. Google Sheets

1. Create one spreadsheet with 4 tabs: **Maintenance**, **Showings**, **Messages**, **Call Log**.
2. Put the header row from `sample-data/*.csv` in each tab (or see `sample-data/sheet-headers.csv`).
3. In n8n, connect a Google Sheets credential and select this spreadsheet in the 4 Google Sheets nodes: *Save Maintenance Ticket*, *Save Showing Request*, *Save Message*, *Log Call*.

The nodes use **auto-map**, so each column is filled by name.

## 3. Gmail alerts

1. Connect a Gmail credential in *Alert On-Call Team* and *Email Call Summary*.
2. Replace `oncall@yourcompany.com` and `office@yourcompany.com` with real addresses.

Emergency and urgent tickets email the on-call team straight away. Every finished call emails the office a summary, the transcript and the recording link.

## 4. Give n8n a public URL

**Production:** run n8n on a VPS with a domain and HTTPS (Docker + Caddy works well).

**Testing on a laptop:** a Cloudflare quick tunnel, no account needed:

```bash
cloudflared tunnel --url http://localhost:5678
```

It prints a `https://something.trycloudflare.com` link. That link changes every time the tunnel restarts.

**Publish (activate) the workflow** in n8n so `/webhook/vapi-ava` is live.

Check it with the sample payloads:

```bash
./test/test-webhook.sh https://YOUR-N8N-DOMAIN/webhook/vapi-ava
```

You should get back JSON like:

```json
{"results":[{"toolCallId":"call_create_maintenance_ticket","result":"Ticket MR-0199-4831 created and marked URGENT. The on-call maintenance team has been alerted and will call back shortly."}]}
```

## 5. Create the Vapi assistant

1. **Assistants → Create Assistant.**
2. **Model:** OpenAI GPT-4.1. Paste the prompt and first message from `vapi/assistant-prompt.md`.
3. **Transcriber:** a multilingual model with English + Spanish (for example Soniox v6 with both languages selected).
4. **Voice:** a clear professional voice (the demo uses Vapi "Clara").
5. **Advanced → Stop Speaking Plan:** *Number of words* = 2 and *Voice seconds* = 0.4, so coughs and background noise don't cut Ava off.
6. **Advanced → Enable End Call Function:** on, so Ava can hang up after goodbye.

## 6. Add the 3 tools

For each file in `vapi/tools/`:

1. **Tools → Create Tool → Function tool.**
2. Set the name and description from the file.
3. **Parameters → JSON:** paste the `parameters` object.
4. **Server URL:** your webhook URL.
5. Publish the tool.

Then in the assistant: **Tools → Add tool** → select `create_maintenance_ticket`, `book_showing` and `take_message`.

## 7. Get the end-of-call report

**Assistant → Advanced → Server URL:** your webhook URL. Keep `end-of-call-report` selected under **Server Messages**.

Vapi also sends status and transcript events to the same URL. The workflow answers them with `{"ok": true}` and ignores them.

## 8. Test

- **Browser:** press **Talk** on the assistant page. Use headphones, or the laptop speakers will echo back into the mic and Ava will keep stopping.
- **Phone:** buy or import a number under **Phone Numbers** and attach the assistant. Inbound calls only. Outbound AI calls in the US need prior written consent (TCPA).

Every call shows up in n8n under **Executions**.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Ava says the ticket number but nothing shows in n8n | The tool's Server URL is wrong, or the workflow is not published |
| `Workflow has issues` / 500 error | A Google Sheets node has no spreadsheet selected. Select it, or disable the Sheets and Gmail nodes while testing |
| Ava keeps stopping mid-sentence | Use headphones; raise *Number of words* in the Stop Speaking Plan |
| Tunnel link stopped working | The quick tunnel restarted and got a new link. Update the 3 tools and the assistant Server URL |
