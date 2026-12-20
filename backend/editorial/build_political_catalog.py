#!/usr/bin/env python3
"""Assemble reviewed research. Never scrape or invent missing assertions.

Run from any directory: python3 backend/editorial/build_political_catalog.py
Research documents remain the editorial source of truth; review updates before
regenerating the asset and run test/political_catalog_test.dart afterwards.
"""
import datetime as dt
import hashlib
import json
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[2]
RESEARCH = ROOT / 'docs/research/presidentielle-2027'
OUTPUT = ROOT / 'backend/catalog/political_parties_2027.json'
UPDATES = json.loads(Path(__file__).with_name('political_updates_2027.json').read_text())
CHECKED_AT = UPDATES['checkedAt']


def build():
    inputs = [json.loads((RESEARCH / f'{area}.json').read_text()) for area in ('left', 'center', 'right')]
    parties = [party for group in inputs for party in group['parties']]
    assert len({p['id'] for p in parties}) == len(parties), 'Duplicate party IDs'
    by_id = {party['id']: party for party in parties}
    for key, change in UPDATES['withdrawals'].items():
        party = by_id[key]
        election = party['election2027']
        assert change['name'] in {p['name'] for p in [*party['leadership'], *election['people']]}
        assert election['status'] in {'support', 'withdrawn'}
        assert dt.date.fromisoformat(change['date']) <= dt.date.fromisoformat(CHECKED_AT)
        election['withdrawal'] = {k: change[k] for k in ('name', 'date', 'outcome')}
        election['summary'] = change['summary']
        election['sourceIds'].append(change['source']['id'])
        party['sources'].append({**change['source'], 'checkedAt': CHECKED_AT})
        if 'unknowns' in change:
            party['unknowns'] = change['unknowns']
    for key, change in UPDATES['campaigns'].items():
        party = by_id[key]
        election = party['election2027']
        source = UPDATES['sources'][change['source']]
        existing = next((s for s in party['sources'] if s['url'] == source['url']), None)
        if existing:
            existing['checkedAt'] = CHECKED_AT
            source = existing
        else:
            party['sources'].append({**source, 'checkedAt': CHECKED_AT})
        if source['id'] not in election['sourceIds']:
            election['sourceIds'].append(source['id'])
        if 'notes' in change:
            party['notes'] = change['notes']
        for field in ('summary', 'status', 'people'):
            if field in change:
                election[field] = change[field]
        if 'unknowns' in change:
            party['unknowns'] = change['unknowns']
        for proposal in change.get('proposals', []):
            party['proposals'].append({**proposal, 'sourceIds': [source['id']]})
    for party in parties:
        ids = {s['id'] for s in party['sources']}
        assert len(ids) == len(party['sources']), f"Duplicate sources: {party['id']}"
        assert party['election2027']['status'] in {'declared', 'selection_pending', 'not_verified', 'conditional', 'support', 'withdrawn'}
        records = [*party['leadership'], party['election2027'], *party['election2027']['people'], *party['proposals']]
        for record in records:
            assert record['sourceIds'] and set(record['sourceIds']) <= ids, f"Missing source: {party['id']} {record}"
        assert len({p['id'] for p in party['proposals']}) == len(party['proposals'])
        for source in party['sources']:
            validate_source(source)
    for candidate in inputs[2].get('additionalCandidates', []):
        ids = {s['id'] for s in candidate['sources']}
        for record in [candidate, *candidate['proposals']]:
            assert record['sourceIds'] and set(record['sourceIds']) <= ids
        for source in candidate['sources']:
            if source['url'] == UPDATES['sources']['resistons']['url']:
                source['checkedAt'] = CHECKED_AT
            validate_source(source)
    rules = inputs[1]['electionRules']
    for key in ('calendar', 'discussion'):
        rules['sources'].append({**UPDATES['sources'][key], 'checkedAt': CHECKED_AT})
    for source in rules['sources']:
        validate_source(source)
    catalog = {
        'schemaVersion': 1,
        'revision': UPDATES['revision'],
        'checkedAt': CHECKED_AT,
        'scope': 'Panorama documentaire de formations françaises actives dans la préparation de 2027, incluant des candidatures annoncées, des soutiens et des partis sans candidat propre vérifié. Les formations sont classées par ordre alphabétique, sans classement de préférence. Le dossier ne constitue pas la liste officielle ni exhaustive des candidats. Chaque source indique sa date de vérification.',
        'electionNotice': UPDATES['electionNotice'],
        'sources': rules['sources'],
        'parties': parties,
        'additionalCandidates': inputs[2].get('additionalCandidates', []),
    }
    identities = json.loads(Path(__file__).with_name("identities.json").read_text())
    media = json.loads((RESEARCH / "portraits.json").read_text())["portraits"] + UPDATES["portraits"]
    portraits = {row["name"]: row for row in media}
    if len(portraits) != len(media) or set(identities) != set(by_id):
        raise ValueError("Identités manquantes ou doublons de portraits")

    def attach(person):
        portrait = portraits[person["name"]]
        file = OUTPUT.parent / "portraits" / Path(portrait["asset"]).name
        person["personId"] = portrait.get("id") or file.stem
        version = (portrait["legacyVersion"] if "à vérifier" in portrait["license"]
                   else hashlib.sha256(file.read_bytes()).hexdigest()[:16])
        person["portrait"] = {
            "file": file.name, "version": version,
            **{key: portrait[key] for key in ("author", "license", "licenseUrl", "sourceUrl")},
        }

    for party in parties:
        party["identity"] = identities[party["id"]]
        for person in party["leadership"] + party["election2027"]["people"]:
            attach(person)
    for candidate in catalog["additionalCandidates"]:
        attach(candidate)
    temporary = OUTPUT.with_suffix(".tmp")
    temporary.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    temporary.replace(OUTPUT)
    print(f"{len(parties)} formations, {sum(len(p['proposals']) for p in parties)} propositions, {len({s['url'] for p in parties for s in p['sources']})} sources distinctes")


def validate_source(source):
    parsed = urlparse(source['url'])
    assert parsed.scheme == 'https' and parsed.netloc, source
    checked = dt.date.fromisoformat(source['checkedAt'])
    assert checked <= dt.date.fromisoformat(CHECKED_AT), source
    if source['publishedAt']:
        assert dt.date.fromisoformat(source['publishedAt']) <= checked, source


if __name__ == '__main__':
    build()
