# Threatix AI — Threat Intelligence, Scam Detection & Digital Trust Platform

[![CI Pipeline](https://github.com/Hackathon-korboo/CyberShield-AI-Scam-Analyzer-Module/actions/workflows/ci.yml/badge.svg)](https://github.com/Hackathon-korboo/CyberShield-AI-Scam-Analyzer-Module/actions/workflows/ci.yml)
[![Backend Pytest Suite](https://img.shields.io/badge/Backend%20Tests-556%20Passed-brightgreen.svg?logo=pytest)](docs/PROJECT_STRUCTURE_AUDIT.md)
[![Frontend](https://img.shields.io/badge/Frontend-React%2018%20%2B%20Vite-blue.svg?logo=react)](frontend)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

**Threatix AI** is a full-stack cybersecurity inspection and digital trust platform combining URL & domain technical forensics, multi-tier AI + deterministic heuristic scam analysis, QR/UPI & email header verification, and cryptographic report tamper protection.

> **Repository Origin & Branding Note:** Threatix AI evolved from the *CyberShield AI* codebase. All user-facing frontend interfaces use **Threatix AI** branding, while selected backend module names, internal database defaults (`cybershield.db`), and smart contract namespaces (`CYBERSHIELD_REPORT_V1`) retain their legacy identifiers for backward compatibility.

---

## 1. Core Capabilities

1. **URL & Domain Scanner (`/scanner`, `/api/v1/scans/url`):**
   - Strict scheme/host syntax validation (`URLNormalizer`) and preflight **SSRF Security Guard** blocking loopback, private RFC 1918 CIDRs, CGNAT, and cloud metadata endpoints (`169.254.169.254`) prior to any outbound request.
   - Live DNS inspection, IP-pinned multi-hop redirect tracing (max 5 hops), TLS/X.509 analysis, HTTP defensive security header evaluation, and threat-feed lookups (`URLhausProvider`, `PhishTankProvider`, curated offline corpus).
2. **Message & SMS Scam Analyzer (`/api/v1/scans/message`):**
   - Local PII masking (`PIIRedactor`) prior to cloud LLM calls, prompt-injection defense, 3-tier cloud LLM failover (**Groq Llama 3.3 -> Google Gemini 1.5 Flash -> OpenAI GPT-4o-mini**) with deterministic offline regex heuristics, and verbatim `EvidenceValidator` grounding.
3. **QR Code & UPI Analyzer (`/api/v1/scans/qr`, `/api/v1/nexus/upi/analyze`):**
   - Client-side QR image decoding (`jsqr`) plus cross-device mobile upload handoff (`/api/v1/session/sync`), NPCI `upi://pay` URI & VPA syntax inspection, scan-to-receive fraud warnings, and combined static phishing signal analysis on embedded QR URLs.
   - *Transparency guarantee:* Syntactically valid UPI IDs are explicitly reported as **unverified** against live banking PSPs (`verification_status: "UNVERIFIED"`).
4. **Email Authenticator (`/api/v1/scans/email`, `/api/v1/nexus/email/authenticate`):**
   - Inspects subject/body phishing heuristics alongside RFC 5322 headers (`From`, `Reply-To`, `Return-Path`, `Authentication-Results`, `Received-SPF`, `DKIM-Signature`) and DNS TXT SPF/DMARC checks (when `dnspython` is available).
5. **Cyber Intelligence Nexus & Integrity Proof:**
   - **Evidence Relationship Graph** (`/graph`), **Golden Hour 1930 Incident Response** (`/golden-hour`), **RDAP & Certificate Transparency Domain Intel** (`/domain`), **Website Security Posture Grading** (`/nexus/security-posture/assess`), **Privacy-Preserving Community Feed** (`/community`), and **RFC 8785 Canonical SHA-256 / Optional EVM Blockchain Report Verification** (`ThreatReportRegistry.sol`).

---

## 2. Project Structure

```text
Threatix AI/
├── .github/workflows/ci.yml       # Automated Pytest, Hardhat, and Vite build CI pipeline
├── .env.example                   # Unified root environment template (placeholders only)
├── .gitignore                     # Ignores .env, *.db, node_modules, venv/.venv, dist, runtime PIDs
├── start.bat / end.bat            # Windows one-click launcher and safe PID-tracked shutdown
├── RUN_TESTS.bat                  # Windows unified test execution script
├── backend/
│   ├── app/
│   │   ├── main.py                # FastAPI entrypoint, sanitized error handlers, DB init
│   │   ├── api/v1/router.py       # 37 API v1 routes (39 OpenAPI paths with / and /health)
│   │   ├── core/                  # Settings (config.py) and X-API-Key / Bearer auth (security.py)
│   │   ├── database/              # SQLAlchemy ORM models, session management, repository
│   │   ├── schemas/               # Pydantic v2 request/response contracts
│   │   └── services/              # Core analyzers, risk engine, Nexus modules, blockchain, & reserved memory/
│   ├── threat_intel/              # URLNormalizer, URLhaus/PhishTank providers, ProviderHealthRegistry, ReputationAssessor
│   ├── backend/                   # Thin compatibility re-exports for legacy `backend.*` test imports
│   ├── tests/                     # 37 Pytest suites (556 automated tests)
│   └── requirements*.txt          # Python production and dev/test dependencies
├── blockchain/
│   ├── contracts/                 # ThreatReportRegistry.sol (Solidity 0.8.24)
│   ├── scripts/deploy.js          # Hardhat local/testnet deployment script
│   └── test/                      # Hardhat smart contract and cross-language hash tests
├── docs/                          # Architecture, audit reports, refactoring changelog, pitch deck, screenshots
└── frontend/
    └── src/
        ├── App.tsx                # React Router configuration and shared shell/footer
        ├── pages/                 # HeroLanding, Dashboard, Scanner, History, ReportDetail, Description, Contributors, Memory, Nexus views
        ├── components/            # Navbar, gauges, badges, verification cards, cross-device handoff
        ├── services/              # api.ts (Axios -> /api/v1) and dormant memoryService.ts
        ├── types/                 # TypeScript contracts (index.ts, memory.ts)
        └── utils/                 # Client-side jsQR decoder & QR pairing generator
```

For full architectural details, see [docs/PROJECT_ARCHITECTURE.md](docs/PROJECT_ARCHITECTURE.md), [docs/PROJECT_STRUCTURE_AUDIT.md](docs/PROJECT_STRUCTURE_AUDIT.md), and [docs/REFACTORING_CHANGELOG.md](docs/REFACTORING_CHANGELOG.md).

---

## 3. Geniffy Long-Term Memory Status

**Current Status: NOT INTEGRATED (Structural Preparation Only).**
- Frontend includes a Geniffy-ready UI page (`frontend/src/pages/Memory.tsx`), types (`frontend/src/types/memory.ts`), and client service (`frontend/src/services/memoryService.ts`) that gracefully falls back to backend SQLite scan history when memory endpoints are unavailable.
- Backend reserves [backend/app/services/memory/__init__.py](backend/app/services/memory/__init__.py) (`GENIFFY_INTEGRATED = False`) for future server-side integration.
- The `geniffy` SDK, `GENIFFY_API_KEY` configuration, `/api/v1/memory/*` backend endpoints, and multi-user authentication are **not implemented yet**.

---

## 4. Setup and Run Instructions

### Prerequisites
- **Python 3.11+** (tested with Python 3.11.9)
- **Node.js 20+** & **npm**
- *(Optional)* Local Hardhat node for real on-chain writes (otherwise local SHA-256 verification mode runs automatically)

### Quick One-Click Launch (Windows)
- Double-click `start.bat` to start FastAPI (`http://127.0.0.1:8000`) and Vite (`http://127.0.0.1:5173`).
- Double-click `end.bat` to safely stop project servers via `.cybershield_pids.json`.

### Manual Setup

1. **Backend:**
   ```bash
   cd backend
   python -m venv .venv
   # Windows: .venv\Scripts\activate  |  Linux/macOS: source .venv/bin/activate
   pip install -r requirements-dev.txt
   copy .env.example .env   # Configure optional API keys (never commit .env)
   python -m uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
   ```
   - API Docs: `http://127.0.0.1:8000/docs`
   - Health: `http://127.0.0.1:8000/api/v1/health`

2. **Frontend:**
   ```bash
   cd frontend
   npm install
   npm run dev
   ```
   - App URL: `http://127.0.0.1:5173` (Vite proxies `/api/*` to `http://127.0.0.1:8000`).

3. **Verification Commands:**
   ```bash
   # Backend PyTest suite (556 tests)
   cd backend && python -m pytest tests -q

   # Frontend TypeScript check & production bundle
   cd frontend && npm run build

   # Blockchain Hardhat tests (requires `npm install` in blockchain/)
   cd blockchain && npx hardhat test
   ```

---

## 5. Current Known Limitations

- **External APIs Require `.env` Keys:** Without `GROQ_API_KEY` / `GEMINI_API_KEY` / `OPENAI_API_KEY`, message scanning uses the deterministic offline heuristic engine; without `URLHAUS_AUTH_KEY` / `PHISHTANK_APP_KEY`, `/api/v1/system/status` reports `not_configured` and relies on local fixtures.
- **No End-User Login System:** Protected routes (`/api/v1/history`, `/reports`, `/reports/investigate`, `/reports/register`) use shared `X-API-Key` / Bearer `API_AUTH_KEY` gating; scan submission endpoints are public.
- **DNS TXT Lookup Dependency:** Email SPF/DMARC DNS TXT queries (`app/services/nexus/email_auth.py`) degrade to `NOT_AVAILABLE` unless optional `dnspython` is installed.
- **Volatile In-Memory State:** `ProviderHealthRegistry` and mobile QR session handoff (`_DEVICE_SYNC_SESSIONS`) reside in process memory and reset on server restarts or serverless cold starts.
- **Frontend Automated Tests:** Frontend currently validates via TypeScript (`tsc`) + Vite build (`npm run build`); unit/browser E2E test harnesses are not installed.

---

*Licensed under the [MIT License](LICENSE).*
