from datetime import datetime, timezone

from app.core import create_access_token, get_password_hash
from app.modules import Country, Domain, Law, User
from app.modules.law.model import LawScrutin


def test_my_votes_requires_login_and_never_exposes_another_users_choice(
    client, auth_user, session, test_user
):
    country = Country(name="France", iso_code="FR")
    domain = Domain(name="Éducation")
    session.add_all([country, domain])
    session.commit()
    law = Law(
        title="Une loi pour les étudiants",
        short_title="Étudiants",
        description="Résumé vérifié",
        country_id=country.id,
        domain_id=domain.id,
        category="Éducation",
        status="pending",
        activity_at=datetime(2026, 10, 6, tzinfo=timezone.utc),
    )
    session.add(law)
    session.commit()
    session.refresh(law)
    assert auth_user.put(
        f"/law/{law.id}/my-vote", json={"position": "pour"}
    ).status_code == 200

    scrutin = LawScrutin(
        uid="VTAN-test-my-votes",
        law_id=law.id,
        vote_date=datetime(2026, 10, 7, tzinfo=timezone.utc),
        source_url="https://www.assemblee-nationale.fr/",
        payload={
            "dateScrutin": "2026-10-07",
            "sort": {"code": "adopté"},
            "syntheseVote": {
                "nombreVotants": 300,
                "decompte": {"pour": 201, "contre": 90, "abstentions": 9},
            },
        },
    )
    session.add(scrutin)
    session.commit()

    mine = auth_user.get("/me/votes")
    assert mine.status_code == 200
    assert mine.json()[0]["voted_at"] is not None
    assert [{k: v for k, v in item.items() if k != "voted_at"} for item in mine.json()] == [
        {
            "law_id": law.id,
            "title": law.title,
            "short_title": "Étudiants",
            "category": "Éducation",
            "status": "pending",
            "activity_at": "2026-10-06T00:00:00",
            "is_active": True,
            "position": "pour",
            "assembly": {
                "pour": 201,
                "contre": 90,
                "abstentions": 9,
                "votants": 300,
                "sort": "adopté",
                "vote_date": "2026-10-07",
            },
        }
    ]

    other = User(
        username="other",
        email="other@test.com",
        hashed_password=get_password_hash("otherPassword"),
        role="user",
    )
    session.add(other)
    session.commit()
    session.refresh(other)
    client.headers["Authorization"] = "Bearer " + create_access_token(
        {"user_id": other.id}
    )
    assert client.get("/me/votes").json() == []
    client.headers.clear()
    assert client.get("/me/votes").status_code == 401
