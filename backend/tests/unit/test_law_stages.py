from datetime import date, datetime, timezone
import io
import json
import zipfile

import pytest

from app.modules.law.sources import LawRecord, apply_agenda, parse_dossiers
from app.modules.law.repository import persist_records

TODAY = date(2026, 10, 3)


def archive(folder, documents):
    data = io.BytesIO()
    with zipfile.ZipFile(data, "w") as output:
        for index, doc in enumerate(documents):
            output.writestr(f"json/{folder}/{index}.json", json.dumps({folder: doc}))
    return data.getvalue()


def dossier(*acts):
    content = archive("dossierParlementaire", [{
        "@xsi:type": "DossierLegislatif_Type",
        "uid": "DL1",
        "titreDossier": {"titre": "Proposition de loi pour le logement"},
        "actesLegislatifs": {"acteLegislatif": list(acts)},
    }])
    records, _ = parse_dossiers(content, 17, today=TODAY)
    return records["an:DL1"]


def act(kind, day=2, **extra):
    return {
        "@xsi:type": kind + "_Type",
        "dateActe": f"2026-10-{day:02}T00:00:00+02:00",
        **extra,
    }


@pytest.mark.parametrize("kind,stage", [
    ("DepotInitiative", "filed"),
    ("SaisieComFond", "committee_referred"),
    ("DiscussionCommission", "committee"),
    ("DepotRapport", "report"),
    ("DiscussionSeancePublique", "plenary"),
    ("RenvoiCMP", "joint_committee"),
])
def test_latest_known_stage_preserves_french_date(kind, stage):
    law = dossier(
        act(kind), act("DepotInitiative", 1),
        act("DiscussionSeancePublique", 4), act("ProcedureAccelere", 3),
    )
    assert law.stage == stage
    assert law.stage_date == date(2026, 10, 2)
    assert law.status == "pending" and law.vote_date is None
    assert law.scheduled_date is None


@pytest.mark.parametrize("chamber,outcome,status", [
    ("AN", "TSORTF03", "adopted"),
    ("AN", "TSORTF07", "rejected"),
    ("SN", "TSORTF03", "pending"),
    ("AN", "unverified", "pending"),
])
def test_explicit_plenary_outcome_without_ballot(chamber, outcome, status):
    decision = act("Decision", codeActe=chamber + "1-DEBATS-DEC",
                   statutConclusion={"fam_code": outcome})
    law = dossier(act("DiscussionSeancePublique"), decision)
    assert law.status == status
    assert not law.scrutins and law.vote_date is None
    assert dossier(decision, act("Promulgation", 3)).status == "promulgated"
    assert dossier(decision, act("RetraitInitiative", 3)).status == "withdrawn"


def meeting(day, topic, *, state="Confirmé", point="Confirmé", ref="DL1"):
    return {
        "@xsi:type": "reunionCommission_type" if topic == "Examen" else "seance_type",
        "cycleDeVie": {"etat": state},
        "timeStampDebut": f"2026-10-{day:02}T09:00:00+02:00",
        "ODJ": {"pointsODJ": {"pointODJ": {
            "cycleDeVie": {"etat": point},
            "typePointODJ": topic,
            "dossiersLegislatifsRefs": {"dossierRef": ref},
        }}},
    }


def test_earliest_confirmed_agenda_by_exact_id_only():
    law = dossier(act("SaisieComFond"))
    voted = LawRecord("an:DL2", "Texte", "url", "assemblee", status="adopted")
    agenda = archive("reunion", [
        meeting(1, "Vote solennel"), meeting(4, "Vote solennel", state="Annulé"),
        meeting(4, "Discussion", point="Eventuel"), meeting(4, "Discussion", ref="DL10"),
        meeting(7, "Vote solennel"), meeting(5, "Examen", ref=["DL1", "DL2"]),
    ])
    apply_agenda(agenda, {law.key: law, voted.key: voted}, TODAY)
    assert (law.scheduled_date, law.scheduled_event) == (date(2026, 10, 5), "committee")
    assert law.stage == "committee_referred" and law.vote_date is None
    assert voted.scheduled_event is None


def test_agenda_does_not_create_ballot_and_refresh_removes_cancelled_date(session, client):
    now = datetime(2026, 10, 3, tzinfo=timezone.utc)
    for topics, expected in [
        ([meeting(4, "Discussion")], "plenary"),
        ([meeting(4, "Discussion"), meeting(4, "Vote solennel")], "vote"),
        ([meeting(4, "Vote solennel", point="Annulé")], None),
    ]:
        law = dossier(act("DepotInitiative"), act("SaisieComFond"))
        records = {law.key: law}
        apply_agenda(archive("reunion", topics), records, TODAY)
        persist_records(session, records, now)
        session.commit()
        data = client.get("/law?group=pending").json()
        assert len(data) == 1
        item = data[0]
        assert item["stage"] == "committee_referred"
        assert item["stage_date"] == "2026-10-02"
        assert item["scheduled_event"] == expected
        assert item["scheduled_date"] == ("2026-10-04" if expected else None)
        assert item["vote_date"] is None and item["status"] == "pending"
        assert client.get(f"/law/{item['id']}").json() == item
