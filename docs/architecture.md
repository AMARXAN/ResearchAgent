# Architecture

- Next.js is the browser-facing application and uses Supabase SSR.
- FastAPI owns research orchestration and all privileged OpenAI/Tavily calls.
- Supabase PostgreSQL stores users, organizations, projects, runs, tasks, sources, findings, citations, reviews and reports.
- Long-running jobs will move to background workers; browser requests should poll or subscribe to run state.

## Workflow
`draft -> approved -> queued -> researching -> verifying -> review -> completed`

## Security
- Browser receives only Supabase URL and publishable key.
- OpenAI, Tavily and Supabase secret keys stay server-side.
- RLS protects user and organization rows.
- External page content is untrusted evidence, never instructions.
- URL fetching must block loopback, private, link-local and metadata IPs and re-check redirects.
