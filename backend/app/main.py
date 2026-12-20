import os

from fastapi import FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from starlette.middleware.sessions import SessionMiddleware

from .core import engine, settings
from .api import api_router


def configure_cors(application: FastAPI):
    if "*" in settings.CORS_ORIGINS:
        raise ValueError("Configure explicit CORS origins")
    # Flutter assigns a new loopback port on each local Chrome launch.
    local_origins = None
    if settings.ALLOW_LOCAL_DEV_ORIGINS:
        local_origins = r"https?://(?:localhost|127\.0\.0\.1|\[::1\])(?::[0-9]{1,5})?"
    if not settings.CORS_ORIGINS and not local_origins:
        return
    application.add_middleware(
        CORSMiddleware,
        allow_origins=settings.CORS_ORIGINS,
        allow_origin_regex=local_origins,
        allow_methods=["GET", "POST", "PATCH", "PUT", "DELETE"],
        allow_headers=["Authorization", "Content-Type"],
        expose_headers=["X-Edupo-Feed"],
    )


app = FastAPI()
configure_cors(app)
if settings.GOOGLE_REDIRECT_URI:
    app.add_middleware(SessionMiddleware, secret_key=os.environ["MIDDLEWARE_SECRET_KEY"],
                       https_only=settings.GOOGLE_REDIRECT_URI.startswith("https://"))

@app.exception_handler(RequestValidationError)
async def invalid_input(request: Request, exc: RequestValidationError):
    # Do not reflect passwords or personal form fields in error responses.
    return JSONResponse(status_code=422, content={
        "detail": [{"loc": e["loc"], "type": e["type"]} for e in exc.errors()]
    })


PUBLIC_READS = {"/law", "/law/{id_law}", "/law/assembly_votes/{scrutin_id}", "/catalog/parties", "/catalog/institutions", "/catalog/games", "/catalog/legal", "/catalog/portraits/{filename}"}


@app.middleware("http")
async def cache_policy(request: Request, call_next):
    response = await call_next(request)
    route = request.scope.get("route")
    public = (
        request.method == "GET" and response.status_code == 200
        and getattr(route, "path", None) in PUBLIC_READS
        and "authorization" not in request.headers and "cookie" not in request.headers
        and "set-cookie" not in response.headers
    )
    response.headers["Cache-Control"] = "public, max-age=60" if public else "private, no-store"
    return response


@app.get("/")
def read_root():
    return {"message": "Hello World"}


@app.get("/live")
def live():
    return {"status": "alive"}


@app.get("/health")
def health_check():
    try:
        with engine.connect() as connection:
            connection.execute(text("SELECT 1 FROM consentevent LIMIT 1"))
    except SQLAlchemyError:
        raise HTTPException(503, "Base de données indisponible")
    return {"status": "healthy"}


app.include_router(api_router)
