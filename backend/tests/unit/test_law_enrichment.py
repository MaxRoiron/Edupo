import io
import json
import zipfile

from app.modules.law.enrichment import document_index, motive_sentence


def _archive(items):
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        for name, value in items.items():
            archive.writestr(name, json.dumps({"document": value}))
    return buffer.getvalue()


def test_document_index_uses_earliest_deposited_text_only():
    base = {
        "legislature": 17,
        "@xsi:type": "texteLoi_Type",
        "provenance": "Texte Déposé",
        "dossierRef": "DL1",
    }
    archive = _archive(
        {
            "json/document/new.json": {
                **base,
                "uid": "PIONANR5L17B2",
                "cycleDeVie": {"chrono": {"dateDepot": "2026-10-02"}},
            },
            "json/document/old.json": {
                **base,
                "uid": "PIONANR5L17B1",
                "cycleDeVie": {"chrono": {"dateDepot": "2026-10-01"}},
            },
            "json/document/adopted.json": {
                **base,
                "uid": "PIONANR5L17B3",
                "provenance": "Séance",
            },
        }
    )
    assert document_index(archive) == {"an:DL1": "PIONANR5L17B1"}


def test_motive_sentence_extracts_an_attributed_objective():
    html = """<h2>EXPOSÉ DES MOTIFS</h2><p>Mesdames, Messieurs,</p>
    <p>La présente proposition de loi vise à faciliter l'accès aux soins dans les communes rurales.</p>
    <h2>PROPOSITION DE LOI</h2><p>Article premier</p>"""
    assert motive_sentence(html) == (
        "La présente proposition de loi vise à faciliter l'accès aux soins dans les communes rurales."
    )


def test_motive_sentence_does_not_invent_a_purpose():
    assert motive_sentence("<p>Un document sans exposé des motifs.</p>") is None


def test_motive_sentence_skips_rhetoric_and_structure_only_claims():
    html = """<h2>EXPOSÉ DES MOTIFS</h2>
    <p>Ce décalage crée une contradiction fondamentale entre les principes affichés et la réalité vécue.</p>
    <p>Le premier volet constitue l’article chapeau de la présente proposition de loi.</p>
    <p>La présente proposition de loi vise à ouvrir le droit de vote local aux résidents étrangers.</p>
    <h2>PROPOSITION DE LOI</h2>"""
    assert motive_sentence(html) == (
        "La présente proposition de loi vise à ouvrir le droit de vote local aux résidents étrangers."
    )


def test_senate_origin_requires_a_deposit_and_an_official_dossier_url():
    from app.modules.law.enrichment import senate_index
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, 'w') as archive:
        for uid, host, kind in [('ok', 'www.senat.fr', 'DepotInitiative_Type'),
                                ('later', 'www.senat.fr', 'DepotInitiativeNavette_Type'),
                                ('other', 'example.org', 'DepotInitiative_Type')]:
            dossier = {'uid': uid, 'titreDossier': {'senatChemin': f'https://{host}/dossier-legislatif/ppl25-171.html'},
                       'actesLegislatifs': [{'codeActe': 'SN1-DEPOT', '@xsi:type': kind}]}
            archive.writestr(f'json/dossierParlementaire/{uid}.json', json.dumps({'dossierParlementaire': dossier}))
    assert senate_index(buffer.getvalue()) == {'an:ok': 'senat-ppl25-171'}


def test_senate_wrapped_html_paragraphs_remain_complete():
    assert motive_sentence('<p>EXPOS&Eacute; DES MOTIFS</p><p>La présente proposition de loi vise à faciliter\nl’accès aux soins dans les communes rurales.</p>') == 'La présente proposition de loi vise à faciliter l’accès aux soins dans les communes rurales.'
