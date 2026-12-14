# Environment variables

## Web (`apps/web/.env.local`)
- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`
- `NEXT_PUBLIC_API_BASE_URL`

## API (`apps/api/.env`)
- `OPENAI_API_KEY`
- `OPENAI_MODEL`
- `TAVILY_API_KEY`
- `CORS_ORIGINS`

Never commit `.env` files or server secrets. Use Vercel environment variables and Google Cloud Secret Manager in production.
