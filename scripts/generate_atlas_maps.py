"""Render the shared Édupo atlas plates. Requires Pillow. Source details in docs/atlas-civique.md."""
import hashlib
import json
import math
import tempfile
import urllib.request
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FR = "https://raw.githubusercontent.com/gregoiredavid/france-geojson/master/"
URLS = [
    FR + "regions-avec-outre-mer.geojson",
    FR + "departements-avec-outre-mer.geojson",
    "https://raw.githubusercontent.com/PublicaMundi/MappingAPI/master/data/geojson/us-states.json",
    "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/v5.1.2/geojson/ne_50m_admin_0_countries.geojson",
    FR + "departements/35-ille-et-vilaine/communes-35-ille-et-vilaine.geojson",
    "https://raw.githubusercontent.com/plotly/datasets/master/geojson-counties-fips.json",
]
OCEAN, GRID, PAPER, LIGHT = "#eef2ff", "#d3dcf6", "#171d2d", "#294ff0"
SHADES = ["#7590f6", "#94b3ff", "#536fe4", "#4461cc", "#7fa1fa", "#b2caff"]
W, H = 1100, 740


def source(url):
    key = hashlib.sha256(url.encode()).hexdigest()[:16]
    cache = Path(tempfile.gettempdir()) / f"edupo-geo-{key}.json"
    if not cache.exists():
        with urllib.request.urlopen(url, timeout=45) as response:
            cache.write_bytes(response.read())
    return json.loads(cache.read_bytes())["features"]


def rings(feature):
    geo = feature["geometry"]
    return geo["coordinates"] if geo["type"] == "MultiPolygon" else [geo["coordinates"]]


def project(bounds, rect):
    west, south, east, north = bounds
    x, y, w, h = rect
    correction = math.cos(math.radians((north + south) / 2))
    scale = min(w / ((east-west)*correction), h / (north-south))
    return lambda lon, lat: (x+w/2+(lon-(east+west)/2)*scale*correction,
                             y+h/2-(lat-(south+north)/2)*scale)


def render_layer(d, features, bounds, rect, mosaic):
    # Clip each pane separately so Alaska's antimeridian islands cannot cross the atlas.
    x, y, w, h = rect
    layer = Image.new("RGBA", (w, h))
    draw = ImageDraw.Draw(layer)
    pos = project(bounds, (0, 0, w, h))
    for i, feature in enumerate(features):
        for polygon in rings(feature):
            west,south,east,north = bounds
            if not any(west <= p[0] <= east and south <= p[1] <= north for p in polygon[0]):
                continue
            for idx, ring in enumerate(polygon):
                points = [pos(p[0], p[1]) for p in ring]
                if max(p[0] for p in points)-min(p[0] for p in points)>w*2:
                    continue
                draw.polygon(points, fill=(SHADES[i%len(SHADES)] if mosaic else '#4565e9') if idx==0 else OCEAN)
                draw.line(points, fill="#f8faff" if mosaic else "#294ff0", width=2)
    d.bitmap((x,y+5),layer.getchannel("A"),fill="#c5d1f1")
    return layer


def font(size):
    return ImageFont.truetype(str(ROOT/"mobile/assets/fonts/Manrope.ttf"), size)


def plate(name, features, bounds, heading, point, insets=(), mosaic=True):
    im = Image.new("RGB",(W,H),OCEAN)
    d = ImageDraw.Draw(im)
    for y in range(14,H,29):
        for x in range(14,W,29):
            d.ellipse((x,y,x+2,y+2), fill=GRID)
    d.text((42,30), heading,font=font(44),fill=PAPER)
    d.text((W-55,36),"N ↑",anchor="rt",font=font(27),fill=LIGHT)
    rect=(60,100,735 if insets else 980,575)
    paint=render_layer(d,features,bounds,rect,mosaic)
    im.paste(paint,rect[:2],paint)
    label, lon, lat = point
    x,y=project(bounds,rect)(lon,lat)
    d.ellipse((x-12,y-12,x+12,y+12),fill="#ddf16a",outline=PAPER,width=3)
    box=d.textbbox((0,0),label,font=font(25)); width=box[2]+26
    left = x+18 if x+width+20 < rect[0]+rect[2] else x-width-18
    d.rounded_rectangle((left,y-21,left+width,y+21),radius=12,fill="#171d2d")
    d.text((left+13,y),label,font=font(25),fill="white",anchor="lm")
    for i,(caption,group,extent) in enumerate(insets):
        row=i//2 if len(insets)>2 else i
        col=i%2 if len(insets)>2 else 0
        px,py=797+col*144,134+row*(169 if len(insets)>2 else 225)
        pw,ph=(135,157) if len(insets)>2 else (255,207)
        d.rounded_rectangle((px,py,px+pw,py+ph),radius=17,fill="#ffffff",outline="#c5d1f1",width=2)
        panel=(px+9,py+10,pw-18,ph-47)
        tile=render_layer(d,group,extent,panel,False)
        im.paste(tile,panel[:2],tile)
        d.text((px+pw/2,py+ph-20),caption,font=font(19),anchor="mm",fill=PAPER)
    if insets:
        d.text((797,681),"Encarts à échelles distinctes",font=font(20),fill="#415078")
    d.line((43,682,84,682),fill=LIGHT,width=4)
    d.text((97,682),"Atlas Édupo",anchor="lm",font=font(22),fill=PAPER)
    target = ROOT / "mobile/assets/images/maps"
    target.mkdir(exist_ok=True, parents=True)
    im.save(target / f"{name}.png", optimize=True)


def main():
    regions,deps,states,countries,communes,counties=map(source,URLS)
    def by(rows,field,values):
        return [r for r in rows if r["properties"][field] in values]
    fr=by(countries,"ADMIN",["France"])
    us=by(countries,"ADMIN",["United States of America"])
    overseas=[(title,fr,extent) for title,extent in [
        ("Guadeloupe",(-61.86,15.81,-60.99,16.54)),("Martinique",(-61.27,14.36,-60.79,14.91)),
        ("Guyane",(-55,2,-51.4,5.9)),("La Réunion",(55.18,-21.4,55.86,-20.85)),
        ("Mayotte",(45,-13.02,45.31,-12.61))]]
    islands=[("Alaska",us,(-170,51,-129,72)),("Hawaï",us,(-161,18.8,-154.6,22.5))]
    for key, features, title in [("fr",fr,"France"),("fr-regions",regions,"Les régions françaises")]:
        plate(key,features,(-5.5,41.1,9.8,51.25),title,("Paris",2.35,48.86),overseas,key!="fr")
    for key, features, title in [("us",us,"États-Unis"),("us-states",states,"Les États fédérés")]:
        plate(key,features,(-125,24,-66,50),title,("Washington, D.C.",-77.037,38.9),islands,key!="us")
    plate("fr-deps",by(deps,"code",["22","29","35","56"]),(-5.25,47.16,-.95,48.93),
          "Les départements de Bretagne",("Rennes",-1.68,48.11))
    plate("fr-local",communes,(-2.31,47.59,-1.02,48.57),"Communes autour de Rennes",("Rennes",-1.68,48.11))
    # Denver is both a city and a county. County 031 is its consolidated boundary.
    plate("us-city",[f for f in counties if f["id"] == "08031"],
          (-105.14,39.59,-104.58,39.94),"Ville et comté de Denver",("Denver",-104.99,39.74),mosaic=False)
    plate("us-local",by(counties,"STATE",["08"]),(-109.15,36.95,-101.95,41.1),"Les comtés du Colorado",("Denver",-104.99,39.74))


if __name__=="__main__":
    main()
