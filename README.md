# AI Voice Receptionist for Property Management (Vapi + n8n)

"Ava" answers a property management company's phone 24/7 in **English and Spanish**. She logs maintenance requests, books rental showings and takes messages for owners. Every request lands in the office's Google Sheet with a reference number, and emergencies alert the on-call team by email within seconds.

Built with **Vapi** (live voice), **n8n** (back office), **Google Sheets** and **Gmail**.

![Architecture](assets/architecture.png)

## The problem

Property managers lose money on the phone:

- Tenants call at night and on weekends about leaks, lockouts and no heat. Voicemail means angry tenants and bigger repair bills.
- Rental leads who reach voicemail call the next listing.
- Owners complain that nobody calls them back.

## What Ava does

| Caller | What Ava does | What lands in the back office |
| --- | --- | --- |
| Tenant with a repair | Collects name, address, unit, callback number, the issue, permission to enter and pets. Sorts it as **emergency / urgent / routine** | Ticket in the *Maintenance* sheet (e.g. `MR-0199-4831`). Emergency and urgent tickets email the on-call team immediately |
| Gas, fire, smoke, CO | Tells the caller to leave and call 911 (and the gas company) **before** anything else | Ticket marked EMERGENCY + alert |
| Rental lead | Area, bedrooms, budget, move-in date, pets, preferred showing time | Request in the *Showings* sheet (e.g. `SH-5239`) for a leasing agent |
| Owner or new owner lead | Takes a message, or the new owner's portfolio and best time to call | Message in the *Messages* sheet (e.g. `MSG-3007`) |
| Every call | Hands back to n8n when the call ends | Summary, transcript, duration and recording link in *Call Log* + email to the office |

Ava never quotes fees, repair times or application decisions, and never gives legal advice. She takes a message for a manager instead.

## How it works

```
Caller ──► Vapi (speech-to-text → GPT-4.1 → voice "Ava")
              │  during the call: function tools
              ▼
         n8n webhook  /webhook/vapi-ava
              ├─ tool-calls ──► Process Tool Calls ──► Reply to Vapi (ticket number, ~0.3 s)
              │                       └─► Split Records ─► Record Type
              │                               ├─ Maintenance ─► Google Sheets ─► Emergency/Urgent? ─► Gmail on-call alert
              │                               ├─ Showing ─────► Google Sheets
              │                               └─ Message ─────► Google Sheets
              ├─ end-of-call-report ─► Extract Call Report ─► Google Sheets (Call Log) ─► Gmail summary
              └─ other events ──────► {"ok": true}
```

n8n answers Vapi **before** it writes to Google Sheets, so the caller never waits on a spreadsheet. The Sheets and Gmail nodes continue on error, so a Google hiccup never breaks a live call.

![n8n workflow](assets/n8n-workflow.png)

## Tested on a real call

In a live browser call, Ava collected the tenant's details one question at a time, sorted the leak as **urgent** and called `create_maintenance_ticket`. n8n returned:

```json
{"results":[{"toolCallId":"call_K71bI3unudkvBXOIGRcYuucu","result":"Ticket MR-0199-8927 created and marked URGENT. The on-call maintenance team has been alerted and will call back shortly."}]}
```

The whole n8n run took 258 ms. Ava read the ticket number back to the caller, confirmed the callback number and ended the call herself (2 min 4 s). The end-of-call report (transcript and recording link) arrived in n8n a few seconds later.

## Repository

```
workflows/ava-voice-receptionist.json   n8n workflow (16 nodes, no credentials)
vapi/assistant-prompt.md                Ava's system prompt and first message
vapi/tools/*.json                       The 3 function tools for Vapi
docs/setup.md                           Step-by-step setup (about 30 minutes)
sample-data/*.csv                       Google Sheets header rows
test/payloads/*.json                    Sample Vapi requests
test/test-webhook.sh                    Test the workflow without a phone call
```

## Quick test (no phone needed)

1. Import `workflows/ava-voice-receptionist.json` into n8n.
2. For a first test, disable the 4 Google Sheets nodes and the 2 Gmail nodes (or connect them).
3. Publish the workflow, then run:

```bash
./test/test-webhook.sh http://localhost:5678/webhook/vapi-ava
```

Response for the urgent leak:

```json
{"results":[{"toolCallId":"call_create_maintenance_ticket","result":"Ticket MR-0199-4831 created and marked URGENT. The on-call maintenance team has been alerted and will call back shortly."}]}
```

Full setup, including the Vapi assistant, tools and a public URL: **[docs/setup.md](docs/setup.md)**.

## Tech notes

- **Voice:** Vapi with GPT-4.1, Soniox v6 multilingual transcriber (English + Spanish) and the Vapi "Clara" voice.
- **Interruptions:** the Stop Speaking Plan needs 2 words and 0.4 s of speech before Ava stops talking, so coughs and background noise don't cut her off.
- **Reference numbers** are created in n8n, not by the AI, so they are never made up.
- **Compliance:** built for inbound calls. Outbound AI calls in the US need prior written consent (TCPA).

## About

Built by **Shoukat Aziz**, Aziz Digital Solutions: AI voice agents, chatbots and n8n automation for businesses.

The company name in the prompt ("Acme Property Management") is a placeholder. Swap in your own.

Licensed under MIT.
