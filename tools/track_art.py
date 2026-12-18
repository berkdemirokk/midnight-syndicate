"""Key art and career cards from the frames of game/devtools/scenarios/track_art.gd.

py -3.10 tools/track_art.py <frame dir> [track_tod=grid|race ...]

Writes game/assets/ui/track_art/<track>_<tod>.jpg (1600x900: loading card, first launch) and
game/assets/ui/track_thumbs/<track>_<tod>.jpg (640x360: career cards). Default shot: race; name the exceptions.
The Bogaz sunset art is also the picture of Istanbul on the city screen (city_previews/istanbul.jpg).
"""
import sys
from pathlib import Path

from PIL import Image

UI = Path(__file__).resolve().parent.parent / "game" / "assets" / "ui"


def main() -> None:
    src = Path(sys.argv[1])
    pick = dict(a.split("=") for a in sys.argv[2:])
    (UI / "track_art").mkdir(exist_ok=True)
    for race in sorted(src.glob("art_*_race.png")):
        key = race.stem[len("art_"):-len("_race")]
        shot = src / f"art_{key}_{pick.get(key, 'race')}.png"
        im = Image.open(shot).convert("RGB")
        im.resize((1600, 900), Image.LANCZOS).save(UI / "track_art" / f"{key}.jpg", quality=86, optimize=True)
        im.resize((640, 360), Image.LANCZOS).save(UI / "track_thumbs" / f"{key}.jpg", quality=88, optimize=True)
        if key == "bogaz_sunset":
            im.resize((1280, 720), Image.LANCZOS).save(UI / "city_previews" / "istanbul.jpg", quality=88, optimize=True)
        print(key, shot.name)


if __name__ == "__main__":
    main()
