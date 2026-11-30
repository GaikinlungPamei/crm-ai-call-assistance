# CRM AI Call Assistance

AI calling CRM demo. Admin uploads leads, Sarvam AI calls them, backend summarizes and sets status, WhatsApp greets.

## Folders
- `backend/` FastAPI + PostgreSQL + Redis/RQ
- `web/`     React (Vite) + Tailwind admin portal
- `app/`     Flutter Android app
- `data/`    sample CSV (test numbers only)

## Start (Windows)
1. `docker compose up -d`  (Postgres + Redis)
2. Backend:
   ```
   cd backend
   python -m venv .venv
   .venv\Scripts\activate
   pip install -r requirements.txt
   copy .env.example .env
   uvicorn app.main:app --reload
   ```
   Open http://127.0.0.1:8000/docs
3. Web portal:
   ```
   cd web
   npm install
   npm run dev
   ```
   Open http://localhost:5173 and log in with ADMIN_EMAIL / ADMIN_PASSWORD from `backend/.env`.
4. App: `cd app` then `flutter create --org com.gravity --project-name crm_app .`

