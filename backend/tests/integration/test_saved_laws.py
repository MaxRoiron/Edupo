from sqlmodel import select

from app.core import create_access_token, get_password_hash
from app.modules import Country, Domain, Law, User
from app.modules.user_saved_law.model import UserSavedLaw


def _law(session):
    country = Country(name="France", iso_code="FR")
    domain = Domain(name="Général")
    session.add_all([country, domain])
    session.commit()
    law = Law(
        title="Une loi à conserver",
        description="Résumé",
        country_id=country.id,
        domain_id=domain.id,
        status="pending",
    )
    session.add(law)
    session.commit()
    session.refresh(law)
    return law


def test_saved_laws_are_private_and_favorite_archive_are_independent(
    client, auth_user, session, test_user
):
    law = _law(session)
    url = f"/law/{law.id}/saved-state"
    assert auth_user.patch(url, json={}).status_code == 422
    assert auth_user.patch(url, json={"favorite": True}).json() == {
        "law_id": law.id,
        "favorite": True,
        "archived": False,
    }
    assert auth_user.patch(url, json={"archived": True}).json() == {
        "law_id": law.id,
        "favorite": True,
        "archived": True,
    }
    assert len(auth_user.get("/me/saved-laws?collection=favorites").json()) == 1
    assert len(auth_user.get("/me/saved-laws?collection=archives").json()) == 1
    assert len(session.exec(select(UserSavedLaw)).all()) == 1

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
    assert client.get("/me/saved-laws").json() == []
    assert client.get(url).json()["favorite"] is False
    assert client.delete(url).status_code == 200
    assert len(session.exec(select(UserSavedLaw)).all()) == 1

    client.headers["Authorization"] = "Bearer " + create_access_token(
        {"user_id": test_user.id}
    )
    assert client.patch(url, json={"favorite": False}).json()["archived"] is True
    assert client.get("/me/saved-laws?collection=favorites").json() == []
    assert len(client.get("/me/saved-laws?collection=archives").json()) == 1
    assert client.delete(url).json()["archived"] is False
    assert client.get("/me/saved-laws").json() == []

    client.headers.clear()
    assert client.get("/me/saved-laws").status_code == 401
    assert client.get(url).status_code == 401
    assert client.patch(url, json={"favorite": True}).status_code == 401
    assert client.delete(url).status_code == 401


def test_hidden_law_cannot_be_saved_or_leaked_in_collection(auth_user, session):
    law = _law(session)
    url = f"/law/{law.id}/saved-state"
    assert auth_user.patch(url, json={"favorite": True}).status_code == 200
    law.hidden_by_admin = True
    session.add(law)
    session.commit()
    assert auth_user.get("/me/saved-laws").json() == []
    assert auth_user.patch(url, json={"archived": True}).status_code == 404
    assert auth_user.patch(url, json={"favorite": False}).json()["favorite"] is False
    assert auth_user.delete(url).status_code == 200


def test_saved_laws_are_removed_with_the_account(auth_user, session):
    law = _law(session)
    assert auth_user.patch(
        f"/law/{law.id}/saved-state", json={"favorite": True}
    ).status_code == 200
    assert auth_user.delete("/me").status_code == 200
    assert session.exec(select(UserSavedLaw)).all() == []
