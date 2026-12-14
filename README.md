# Research Agent

Evidence-led AI research workspace for Mongolian and English research.

## Stack
- Web: Next.js App Router, React, TypeScript
- API: FastAPI
- Data/Auth: Supabase PostgreSQL and Supabase Auth SSR helpers
- AI/Search: OpenAI API and Tavily
- Deployment targets: Vercel (web), Google Cloud Run (API)

## Structure
- `apps/web`: browser dashboard
- `apps/api`: research API
- `supabase/migrations`: schema, RLS, Auth bootstrap
- `docs`: architecture, environment and development plan

## Local setup

### Web
```bash
cd apps/web
cp .env.example .env.local
npm install
npm run dev
```

Set `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, and `NEXT_PUBLIC_API_BASE_URL`.

### API
```bash
cd apps/api
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload --port 8000
```

Set server-only `OPENAI_API_KEY`, `TAVILY_API_KEY`, and `CORS_ORIGINS`.

## First research endpoint

`POST /v1/research/run`

Example request:
```json
{
  "question": "What are the current barriers to renewable energy adoption in Mongolia?",
  "language": "en",
  "search_depth": "basic",
  "max_sources": 6
}
```

The MVP searches Tavily, deduplicates URLs, synthesizes retrieved excerpts with OpenAI, and restricts generated citation IDs to retrieved source IDs.

## Important MVP limitations

This is an initial working scaffold, not a production-ready service. The first workflow is synchronous. Persistent run/report storage, user-authorized API access, background queues, live progress, independent claim verification, SSRF-safe extraction, rate limiting, audit/usage metering, and PDF/DOCX export remain to be implemented and tested. Do not expose the API publicly until authentication, authorization, quotas, and abuse protection are in place.

Never commit `.env`, API keys, Supabase secret/service-role keys, or other credentials.
