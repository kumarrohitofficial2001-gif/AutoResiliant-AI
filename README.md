# AUTORESILIENT AI — MVP

**Resilient supply chains for Indian automotive Tier-2 / Tier-3 MSMEs.** It is a shared supplier-intelligence and disruption-recovery network where each supplier controls what it shares. AI agents recommend recovery options, and authorised people approve them.

Built from *AUTORESILIENT AI BRD v1.0 (25 Nov 2026)*. Baseline stack (BRD 10.3): **React web UI + FastAPI + SQLAlchemy (SQLite by default, PostgreSQL supported) + a modular agent orchestrator**. The SAP S/4HANA and logistics integrations are mock adapters. They are clearly labelled and sit behind the same interfaces a live connector would use. All demo data is sample data.

---

## 1. Run on localhost (Windows)

**Prerequisites:** Python 3.10–3.13 ("Add python.exe to PATH" ticked) and Node.js 18+ (LTS).

```bat
:: 1. Unzip, then open Command Prompt in the autoresilient-ai folder
setup_windows.bat            :: venv + pip install + .env + seed demo data + npm.cmd install

:: 2. Window 1 – API on http://localhost:8000
start_backend.bat

:: 3. Window 2 – web app on http://localhost:5173
start_frontend.bat
```

Open **http://localhost:5173**. Every demo account uses the password **`Demo@123`**. The login page has one-click buttons for each account.

<details><summary>Manual commands (if you prefer not to use the .bat files)</summary>

```bat
cd backend
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
python -m app.seed
python -m uvicorn app.main:app --reload --port 8000

:: new window
cd frontend
npm.cmd install
npm.cmd run dev
```
</details>

**macOS / Linux:** run `./setup_mac_linux.sh`, then `./start_backend.sh` and `./start_frontend.sh`.

**Single-port option:** run `npm.cmd run build` in `frontend`. The backend then serves the built UI at http://localhost:8000.

**Other useful links**
- API docs (OpenAPI/Swagger): http://localhost:8000/api/docs. The OpenAPI JSON is at `/api/v1/openapi.json`.
- Run the tests with `run_tests.bat`. There are 47 tests: AC-01 to AC-14, the negative scenarios in BRD 18.3, and the v3.1 control tower, live feed, suggestions and persona checks.
- Reset the demo data with `reset_demo_data.bat`. Stop the backend first.

## 2. Demo personas (v3.1: 5 roles, each opens a different portal layout)

The password for all five is **`Demo@123`**. On the login page, clicking a persona card signs straight in.

| Email | Persona | What they see first | Approval authority |
|---|---|---|---|
| anita.admin@puneprecision.in | **Tenant Admin**. Member of both plants (Bhosari & Chakan), so the plant switch in the command bar works for her. | All 11 modules, governance band, imports, audit | None (she is a maker, not a checker) |
| rohan.buyer@puneprecision.in | **Procurement & Supply Buyer (Maker)** | Recovery focus and Top-3 AI suggestions; can assign a supplier to a case | Procurement gate, but **maker-checker blocks him from approving his own plans** |
| vikram.approver@puneprecision.in | **Operations & Plant Approver (Checker)** | Gates awaiting his decision and affected production orders | Procurement, quality, production and financial gates (₹50 L limit) |
| meera.logistics@puneprecision.in | **Logistics & Corridor Coordinator** | Pune cluster corridor map and live transit telemetry at the top | Logistics gate |
| suresh@chakansteel.in | **Supplier Partner** (Chakan Steel) | An isolated self-service and consent portal; every buyer API returns 403 | None |

Background accounts that are not demo personas also exist: `rep@<supplier>.demo` for the other 13 suppliers, used by the tests, and `platform@autoresilient.demo` for the certification verification desk.

## 3. Five-minute demo (v3.1 control tower)

The full click-through is in **`docs/DEMO_SCRIPT.md`**. In short:
1. Sign in as **Rohan (buyer)**. The Control Tower opens in Command Dark mode with:
   - 5 live KPI cards
   - the 7-stage agentic pipeline
   - a coral **#1 critical stock-out** card showing the stock-vs-PO runway
   - the corridor map
   - the top-5 suppliers bar chart and the category exposure donut
   - the live event stream (a new event every 4 s)
2. Click **⚡ Simulate Live Event**. A QC rejection blocks 30 sheets, and the cover, runway, sparkline and suggestions recalculate immediately. Press it again for a corridor closure (+90 min ETA), an adapter timeout, or a supplier slip.
3. Scroll down to the **Live AI Supplier Suggestions & Proximity Matrix**:
   - Distances and Express vs FTL transit are measured from your plant.
   - Aurangabad shows **HARD GATE FAIL** (expired IATF 16949).
   - Kolhapur shows **UNKNOWN** (adapter timeout, stale capacity).
   - Click **Assign to Case** on Chakan Steel. This submits the option into the approval gates; nothing is executed.
4. Sign in as **Vikram** and approve the procurement, quality and financial gates. Sign in as **Meera** and approve the logistics gate. Then, as Rohan, initiate the actions.
5. On any page, try **? How to Use** (Help Desk and 30-second Spotlight Tour), **Ctrl+K** search, the hover previews on the left-banner navigation, and the ☀/☾ theme toggle.
6. Sign in as **Suresh** to see the isolated supplier portal and revoke a consent instantly.

## 4. Architecture

```
React (Vite) UI ──/api/v1──► FastAPI (stateless, JWT, X-Organisation-Id tenant context, RBAC, rate limit, correlation IDs)
                              ├─ services: permissions (consent gate) · inventory (deterministic cover) · imports · workflow (gates, action guard) · state machine · notifications · audit
                              ├─ agents/orchestrator: Sensing → Inventory impact → Supplier intelligence → Compliance & risk → Logistics → Recovery recommendation
                              │      bounded retries/timeouts · versioned JSON output schemas · AgentRun log · agents receive only permission-filtered data
                              ├─ adapters: ERPAdapter (MockS4Hana) · LogisticsProvider (Mock) · ActionConnector (MockS4Hana) – swap for SAP Integration Suite connectors
                              └─ SQLAlchemy ► SQLite (default) / PostgreSQL
```

**How it maps to SAP BTP (BRD 10.2):**
- Deploy the FastAPI service to the BTP Cloud Foundry or Kyma runtime.
- Replace the `adapters/` with connectors that use SAP Integration Suite and the Destination service.
- Set `AI_PROVIDER=openai_compatible` and point `AI_BASE_URL` at your Generative AI Hub / AI Core proxy. This enables an optional narrative summary. It is display-only and never changes scores or gates.
- Use SAP Build Process Automation for the approval inbox if you want it. The server-side guard stays in force either way.

## 5. Project layout

```
backend/app/
  main.py            FastAPI app, middleware, router wiring, optional SPA serving
  models.py          BRD 9.1 data model (+ qualification, events, imports, notifications, weights, feedback)
  agents/            schemas.py (versioned outputs) · specialists.py (6 agents) · orchestrator.py · llm.py (optional narrative)
  services/          permissions · inventory · imports · workflow · statemachine · sanitize · notifications · freshness
  adapters/          erp.py · logistics_provider.py · action_connector.py  (mock implementations)
  routers/           auth · organisations · suppliers (+portal, consent) · master_data · imports · cases · workflow · insights · integrations
  seed.py            SAMPLE dataset for the Appendix A scenario + negative-test fixtures
backend/tests/       acceptance (AC-01..14) + unit tests
frontend/src/        pages/ (Dashboard, Cases, NewCase, CaseDetail, Approvals, Suppliers, SupplierPortal, Imports, EnterpriseData, Reports, Audit, Settings, Notifications)
samples/             CSV files for the non-SAP import route (one contains deliberate errors)
docs/                BRD_TRACEABILITY.md · DEMO_SCRIPT.md
```

## 6. Configuration (`backend/.env`)

| Variable | Purpose |
|---|---|
| `DATABASE_URL` | SQLite by default. For Postgres: `postgresql+psycopg://…`, then `pip install -r requirements-postgres.txt` (`docker-compose.yml` provides one). |
| `JWT_SECRET` | **Change this** for anything beyond local demo use. |
| `MOCK_LOGISTICS_FAIL_CITIES` | Origins for which the mock logistics API times out (demonstrates AC-14). |
| `LIVE_TICK_SECONDS` | Live-feed cadence (default 4; the server throttles per tenant, so any number of open browsers produce one stream). |
| `MOCK_ERP_AVAILABLE` | Set to `false` to see how an ERP outage is handled (503 UNAVAILABLE; no false conclusions). |
| `AI_PROVIDER` / `AI_BASE_URL` / `AI_API_KEY` / `AI_MODEL` | Optional narrative summary. It also needs the tenant setting *Allow minimised summaries to an approved AI provider*. |

Tenant rules can be changed in the UI under **Administration**: maker-checker, freshness thresholds, severity buffer, financial-gate threshold and versioned ranking weights. Every change is audited.

## 6b. What's new in v3.0/v3.1

| Upgrade | Where |
|---|---|
| Command Dark (default) and Shop-Floor Light themes, executive command bar (plant pin and switch, role badge, Ctrl+K search, theme toggle, ? How to Use, Simulate Live Event) | `frontend/src/App.jsx`, `styles.css` |
| Control-tower dashboard: 5 KPI cards, sparkline, coral focal card with runway bar, interactive corridor map, top-5 grouped bars, category donut | `pages/Dashboard.jsx`, `components/charts.jsx`, `GET /api/v1/control-tower` |
| Live telemetry (FR-036): 20-event script, 4 s ticks, pipeline pulse, live feed, simulated shocks | `services/live.py`, `GET /api/v1/live-feed`, `POST /api/v1/live-feed/simulate` |
| Live AI Supplier Suggestions & Proximity Matrix (FR-037) | `services/suggestions.py`, `services/geo.py`, `GET /api/v1/suggestions`, `POST /api/v1/suggestions/assign` |
| 5-role personas with tailored navigation and hero widgets (FR-038), server-enforced | `services/personas.py`, `GET /api/v1/nav-summary` |
| Help Desk drawer, 30-second Spotlight Tour, left-banner hover previews, badge tooltips (FR-034/035/039) | `components/HelpDesk.jsx`, `help.js`, `components/ui.jsx` |
| Expanded dataset: 2 tenants, 14 suppliers, 12 materials, 18 PO lines, 16 production orders, 6 cases, 12 snapshots per tenant, 20-event script | `backend/app/seed.py` |

**Guardrails kept in v3.1:**
- **Live signals only inform people.** A simulated shock adds a timeline note ("re-analysis recommended") but never changes a case, approval or action.
- **Assigning a supplier only submits it for approval.** "Assign to Case" puts the option into the normal gates; it never approves or executes anything.
- **The live stream is labelled.** Scripted events carry a **SIM** tag. Real governance blocks, such as blocked actions and denied approvals, are streamed as **REAL**.
- **The simulation can run indefinitely.** Each 20-event cycle is net-zero for stock, and corridor delays recover on their own.

## 7. Known limitations (disclose to the jury, BRD 17 Phase 6)

- **Live telemetry is simulated.** The event stream and the stock-tick and ETA-slip updates come from a scripted simulator (tagged SIM), and road distances are approximate (great-circle distance × 1.3).
- **Integrations are simulated.** There is no live SAP S/4HANA, carrier/TMS or external risk feed. Mock data is labelled `MOCK_*` / "simulated".
- **Authentication** is local email + password with JWT. Production should use SAP Identity Authentication / OIDC (`authentication_subject` is reserved for this).
- **Notifications** are in-app only. Email, SMS and WhatsApp are an open decision (BRD 20.3).
- **Secrets and infrastructure:** use a managed secret store, TLS termination, encryption at rest, backups, malware scanning of uploads, and a retention policy before production use (BRD 13.1).
- **Rate limiting** is in-memory per process. Use an API gateway in production.
- **Scenario D** (production reallocation) is intentionally not generated unless validated production constraints exist.
- **Ranking weights** are demo values, pending product-owner and pilot sign-off (BRD 8.3).
- **Testing:** the automated suite was run on SQLite. PostgreSQL is supported through SQLAlchemy but should be smoke-tested in your environment.
