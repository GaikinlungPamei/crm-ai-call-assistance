from fastapi import Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware

from . import auth
from .config import settings
from .db import Base, engine
from .routers import calls, leads, stats, webhooks

app = FastAPI(title="CRM AI Call Assistance")

app.add_middleware(
    CORSMiddleware,
    allow_origins=[o.strip() for o in settings.cors_origins.split(",")],
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.on_event("startup")
def create_tables():
    # Demo only. Use Alembic later.
    Base.metadata.create_all(bind=engine)


@app.get("/health")
def health():
    return {"ok": True}


protected = [Depends(auth.require_user)]
app.include_router(auth.router)
app.include_router(leads.router, dependencies=protected)
app.include_router(calls.router, dependencies=protected)
app.include_router(stats.router, dependencies=protected)
app.include_router(webhooks.router)  # Sarvam/Meta call these, token-checked inside
