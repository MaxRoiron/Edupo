from ..modules import users_router, oauth_router, user_data_router, institution_router, country_router, law_router, stats_router
from ..modules.user_vote.router import router as user_vote_router
from ..modules.user_saved_law.router import router as user_saved_law_router

from fastapi import APIRouter

api_router = APIRouter()

api_router.include_router(users_router)
api_router.include_router(oauth_router, prefix="/auth", tags=["OAuth"])
api_router.include_router(user_data_router)
api_router.include_router(institution_router)
api_router.include_router(country_router)
api_router.include_router(law_router)
api_router.include_router(user_vote_router)
api_router.include_router(user_saved_law_router)
api_router.include_router(stats_router)
