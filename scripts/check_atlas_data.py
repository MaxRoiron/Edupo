"""Check the offline atlas against the backend edition, without downloading data."""
import json
from datetime import date
from pathlib import Path
from urllib.parse import urlsplit


ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "backend/catalog/institutions.json"
MOBILE = ROOT / "mobile/assets/data/atlas"
FIELDS = "id name capital leader role assembly structure fact source verified".split()


def load(filename):
    data = json.loads((MOBILE / filename).read_bytes())
    if filename.endswith("-info.json"):
        code = filename.split("-")[0]
        countries = json.loads(CATALOG.read_bytes())["countries"]
        expected = next(c["territories"] for c in countries if c["code"] == code)
        if data != expected:
            raise ValueError(f"{filename} differs from the published catalog")
    return data


def index(items, expected, label):
    by_id = {item["id"]: item for item in items}
    if len(by_id) != len(items) or set(by_id) != expected:
        raise ValueError(f"{label}: duplicate or unexpected IDs, difference {set(by_id) ^ expected}")
    return by_id


def check(country, count, insets):
    data = load(f"{country}-map.json")
    infos = load(f"{country}-info.json")
    if len(infos) != count:
        raise ValueError(f"{country}: expected {count} profiles, got {len(infos)}")
    areas = index(data["areas"], {info["id"] for info in infos}, f"{country} areas")
    panes = index(data["insets"], insets, f"{country} insets")
    for info in infos:
        code = info["id"]
        for field in FIELDS:
            if not isinstance(info.get(field), str) or not info[field].strip():
                raise ValueError(f"{code}: missing {field}")
        source = urlsplit(info["source"])
        if source.scheme != "https" or not source.hostname:
            raise ValueError(f"{code}: invalid source URL")
        date.fromisoformat(info["verified"])

        area = areas[code]
        x, y, w, h = area["bounds"]
        if not (0 <= x < x + w <= data["width"] and 0 <= y < y + h <= data["height"]):
            raise ValueError(f"{code}: area outside the map")
        if code in panes:
            left, top, width, height = panes[code]["bounds"]
            if not (left <= x and top <= y and x + w <= left + width and y + h <= top + height):
                raise ValueError(f"{code}: area outside its inset")
        if not area["rings"]:
            raise ValueError(f"{code}: no geometry")
        for ring in area["rings"]:
            if len(ring) < 8 or len(ring) % 2 or ring[:2] != ring[-2:]:
                raise ValueError(f"{code}: incomplete ring")
            # Projected coordinates and bounds are individually rounded to two decimals.
            if not all(x - .01 <= u <= x + w + .01 and y - .01 <= v <= y + h + .01
                       for u, v in zip(ring[::2], ring[1::2])):
                raise ValueError(f"{code}: geometry outside zoom bounds")
    print(f"{country}: {count} matching profiles and areas, {len(panes)} insets")


if __name__ == "__main__":
    check("fr", 18, {"01", "02", "03", "04", "06"})
    check("us", 50, {"AK", "HI"})
