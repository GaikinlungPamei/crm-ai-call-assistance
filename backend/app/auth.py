from datetime import datetime, timedelta, timezone

import jwt
from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel

from .config import settings

router = APIRouter(prefix="/auth", tags=["auth"])
bearer = HTTPBearer(auto_error=False)


class LoginIn(BaseModel):
    email: str
    password: str


@router.post("/login")
def login(body: LoginIn):
    # Demo: one admin user from .env. Move to a users table later.
    if body.email != settings.admin_email or body.password != settings.admin_password:
        raise HTTPException(401, "Wrong email or password")
    exp = datetime.now(timezone.utc) + timedelta(hours=12)
    token = jwt.encode({"sub": body.email, "exp": exp}, settings.secret_key, algorithm="HS256")
    return {"token": token, "email": body.email}


def require_user(cred: HTTPAuthorizationCredentials | None = Depends(bearer)) -> str:
    if cred is None:
        raise HTTPException(401, "Log in first")
    try:
        return jwt.decode(cred.credentials, settings.secret_key, algorithms=["HS256"])["sub"]
    except jwt.PyJWTError:
        raise HTTPException(401, "Session expired. Log in again")
