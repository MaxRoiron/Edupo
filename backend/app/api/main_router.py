from ..modules import users_router, oauth_router, user_data_router, institution_router, country_router, law_router, stats_router
from ..modules.user_vote.router import router as user_vote_router
from ..modules.user_saved_law.router import router as user_saved_law_router

from fastapi import APIRouter
from ..core import settings
from ..modules.legal import router as legal_router
from ..modules.privacy import router as privacy_router
from ..modules.political_party.router import router as catalog_router

api_router = APIRouter()

api_router.include_router(users_router)
if settings.GOOGLE_REDIRECT_URI:
    api_router.include_router(oauth_router, prefix="/auth", tags=["OAuth"])
api_router.include_router(privacy_router)
api_router.include_router(legal_router)
api_router.include_router(catalog_router)
api_router.include_router(user_data_router)
api_router.include_router(institution_router)
api_router.include_router(country_router)
api_router.include_router(law_router)
api_router.include_router(user_vote_router)
api_router.include_router(user_saved_law_router)
api_router.include_router(stats_router)
