"""Maslak street row 02: a business-district frontage for the Maslak mid-rise slots (photo_fronts.gd, istanbul_maslak
second group). The old pair modern_row_01 + neon_row_01 put a neon arcade (game cabinets) beside the start straight;
this row is four glass office buildings over a lit lobby.

  maslak_row_02.jpg        day picture, 4 houses of 512 x 1024 px (8 m by 21.3 m each, like modern_row_01)
  maslak_row_02_night.jpg  night picture of the same houses (lit offices and lobby on black)

Houses 0 and 2 are modern_row_01 houses 0 and 3 as they are (the two glass offices of that picture). Houses 1 and 3 keep
those lobbies (bottom 280 px, canopy band included) and get a curtain wall above from the generated office elevation
maslak_facades/maslak_01.png (3 bays, 4 floors at the source's own floor height), one blue-grey and one smoked bronze.
Their night picture is derived like build_maslak_rows.py: the room light behind each pane, frames black, about a third
of the office runs dark (seeded, the same every run).

Run from the repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_maslak_rows_02.py
Pillow and numpy only.
"""
import numpy as np
from PIL import Image, ImageFilter

SRC = 'assets_src/ai_generated/chatgpt/maslak_facades/maslak_01.png'
DIR = 'game/assets/world/kits/photo_fronts/'
MODERN = DIR + 'modern_row_01.jpg'
MODERN_NIGHT = DIR + 'modern_row_01_night.jpg'
HW, HH = 512, 1024  # one house of the atlas
LOBBY_Y = 744  # modern_row_01: the office floors end here, the canopy band and the lobby follow
BAY_PX = 154.5  # maslak_01: mullion every 154.5 px from x 8 (build_maslak_rows.py BOX)
FLOOR_PX = 188.4  # floor lines every 188.4 px from y 221
X0, Y0 = 8, 221
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
# per curtain house: glass tint (multiplies the picture), source crop start bay
CURTAIN = [
	{"src_house": 0, "tint": (0.92, 0.97, 1.04), "bay": 1},  # blue-grey, as generated
	{"src_house": 3, "tint": (0.86, 0.76, 0.64), "bay": 4},  # smoked bronze
]


def curtain_crop(bay: int) -> tuple[np.ndarray, np.ndarray]:
	"""3 bays by 4 floors of the source (day rgb 0..1, frame mask), resized to the house width and the floors' height."""
	src = np.asarray(Image.open(SRC).convert('RGB')).astype(np.float32) / 255.0
	x = int(round(X0 + bay * BAY_PX))
	w = int(round(3 * BAY_PX))
	h = int(round(4 * FLOOR_PX))
	a = src[Y0:Y0 + h, x:x + w]
	lum = a @ LUMA
	sat = a[:, :, 2] - a[:, :, 0]
	col_frame = ((lum > 0.5) & (sat < 0.08)).mean(0) > 0.2
	row_dark = (lum.mean(1) < 0.36) | (lum.mean(1) > 0.55)
	frame = np.zeros_like(lum, dtype=bool)
	frame[:, col_frame] = True
	frame[row_dark, :] = True
	frame = np.asarray(Image.fromarray((frame * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 127
	return a, frame


def to_size(a: np.ndarray, w: int, h: int) -> np.ndarray:
	return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(np.float32) / 255.0


def main() -> None:
	day_src = np.asarray(Image.open(MODERN).convert('RGB')).astype(np.float32) / 255.0
	night_src = np.asarray(Image.open(MODERN_NIGHT).convert('RGB')).astype(np.float32) / 255.0
	day = np.zeros((HH, 4 * HW, 3), np.float32)
	night = np.zeros_like(day)
	rng = np.random.default_rng(4412)  # fixed: the same lit offices every build
	for slot, mod_house in enumerate([0, None, 3, None]):
		x0 = slot * HW
		if mod_house is not None:
			day[:, x0:x0 + HW] = day_src[:, mod_house * HW:(mod_house + 1) * HW]
			night[:, x0:x0 + HW] = night_src[:, mod_house * HW:(mod_house + 1) * HW]
			continue
		c = CURTAIN[slot // 2]
		sx = c["src_house"] * HW
		day[LOBBY_Y:, x0:x0 + HW] = day_src[LOBBY_Y:, sx:sx + HW]
		night[LOBBY_Y:, x0:x0 + HW] = night_src[LOBBY_Y:, sx:sx + HW]
		a, frame = curtain_crop(c["bay"])
		lum = a @ LUMA
		tinted = a * np.array(c["tint"], np.float32)
		day[:LOBBY_Y, x0:x0 + HW] = to_size(tinted, HW, LOBBY_Y)
		# night: room light where the pane is brighter than bare glass, under the ceiling of each floor; whole half-bays dark
		room = np.clip((lum - 0.38) * 3.0, 0.0, 1.0)  # (lum - 0.28) * 2.2 lit the bare glass as much as the desks: flat beige panes
		fy = (np.arange(a.shape[0]) % FLOOR_PX) / FLOOR_PX
		ceil = np.clip(1.25 - fy * 1.0, 0.4, 1.2)[:, None]
		glow = np.clip((0.45 + 0.8 * room) * ceil, 0.0, 1.0)  # 0.12 base: murky brown panes, an office at night is lit right through
		glow[frame] = 0.0
		pane = ~frame
		floors = (np.arange(a.shape[0]) // FLOOR_PX).astype(int)
		runs = (np.arange(a.shape[1]) // (BAY_PX * 1.5)).astype(int)  # 1.5-bay office runs: 2 per floor
		lit = rng.random((floors.max() + 1, runs.max() + 1)) < 0.72
		lit[np.arange(lit.shape[0]), rng.integers(0, lit.shape[1], lit.shape[0])] = True  # every floor keeps a lit office
		level = rng.uniform(0.8, 1.0, lit.shape)
		glow *= (lit * level)[floors][:, runs]
		warm = np.array([1.0, 0.7, 0.4], np.float32) if slot == 1 else np.array([1.0, 0.86, 0.66], np.float32)  # warm and neutral office light
		n = np.power(glow, 0.8)[:, :, None] * warm * 0.9 + pane[:, :, None] * np.array([0.02, 0.03, 0.05], np.float32)  # dark panes: navy glass, not black holes  # p95 of the modern_row_01 night picture's lit offices sits near 0.55; 0.62 read grey-brown
		night[:LOBBY_Y, x0:x0 + HW] = to_size(n, HW, LOBBY_Y)
	Image.fromarray((np.clip(day, 0, 1) * 255).astype(np.uint8)).save(DIR + 'maslak_row_02.jpg', quality=90)
	Image.fromarray((np.clip(night, 0, 1) * 255).astype(np.uint8)).save(DIR + 'maslak_row_02_night.jpg', quality=90)
	assert day.shape == (1024, 2048, 3)
	print('maslak_row_02: day mean %.3f, night mean %.3f' % (day.mean(), night.mean()))


if __name__ == '__main__':
	main()
