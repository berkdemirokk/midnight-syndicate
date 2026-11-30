class_name I18n
extends RefCounted
## Every visible UI string goes through I18n.t(key). Language comes from Settings.language ("tr" or "en").
## Every key must have both languages (checked by tests/test_ui.gd).

const DICT: Dictionary = {
	"menu.race": {"tr": "YARIŞ", "en": "RACE"},
	"menu.garage": {"tr": "GARAJ", "en": "GARAGE"},
	"menu.settings": {"tr": "AYARLAR", "en": "SETTINGS"},
	"menu.quit": {"tr": "ÇIKIŞ", "en": "QUIT"},
	"menu.version": {"tr": "SÜRÜM %s", "en": "VERSION %s"},
	"menu.tagline": {"tr": "GECE SOKAK YARIŞI", "en": "NIGHT STREET RACING"},
	"menu.coming_soon": {"tr": "Yakında", "en": "Coming soon"},
	"hud.lap": {"tr": "TUR", "en": "LAP"},
	"hud.lap_of": {"tr": "%d / %d", "en": "%d / %d"},
	"hud.of": {"tr": "/ %d", "en": "/ %d"},
	"hud.time": {"tr": "SÜRE", "en": "TIME"},
	"hud.lap_time": {"tr": "TUR SÜRESİ", "en": "LAP TIME"},
	"hud.best": {"tr": "EN İYİ", "en": "BEST"},
	"hud.kmh": {"tr": "km/sa", "en": "KM/H"},
	"hud.nitro": {"tr": "NİTRO", "en": "NITRO"},
	"hud.drift": {"tr": "DRIFT", "en": "DRIFT"},
	"hud.banked": {"tr": "KAYDEDİLDİ", "en": "BANKED"},
	"hud.wrong_way": {"tr": "TERS YÖN", "en": "WRONG WAY"},
	"hud.go": {"tr": "BAŞLA", "en": "GO"},
	"hud.finished": {"tr": "BİTTİ", "en": "FINISHED"},
	"hud.gear_reverse": {"tr": "R", "en": "R"},
	"hud.gear_neutral": {"tr": "N", "en": "N"},
	"hud.no_time": {"tr": "--:--.--", "en": "--:--.--"},
	"hud.you": {"tr": "Sen", "en": "You"},
	"hud.rival": {"tr": "Rakip", "en": "Rival"},
	"hud.percent": {"tr": "%% %d", "en": "%% %d"},
	"hud.track_name": {"tr": "Boğaz Sahil", "en": "Bosphorus Shore"},
	"hud.track_info": {"tr": "%s  |  %.1f km", "en": "%s  |  %.1f km"},
	# Touch controls (vehicles/touch/touch_controls.gd). Nitro and drift reuse the HUD keys.
	"touch.brake": {"tr": "FREN", "en": "BRAKE"},
	"touch.reset": {"tr": "YOLA DÖN", "en": "RESET"},
	"ord.st": {"tr": ".", "en": "ST"},
	"ord.nd": {"tr": ".", "en": "ND"},
	"ord.rd": {"tr": ".", "en": "RD"},
	"ord.th": {"tr": ".", "en": "TH"},
	"results.title": {"tr": "SONUÇLAR", "en": "RESULTS"},
	"results.won": {"tr": "KAZANDIN", "en": "YOU WON"},
	"results.done": {"tr": "YARIŞ BİTTİ", "en": "RACE COMPLETE"},
	"results.col_pos": {"tr": "SIRA", "en": "POS"},
	"results.col_driver": {"tr": "SÜRÜCÜ", "en": "DRIVER"},
	"results.col_time": {"tr": "SÜRE", "en": "TIME"},
	"results.col_gap": {"tr": "ARA", "en": "GAP"},
	"results.col_best": {"tr": "EN İYİ TUR", "en": "BEST LAP"},
	"results.leader": {"tr": "LİDER", "en": "LEADER"},
	"results.reward_cash": {"tr": "NAKİT", "en": "CASH"},
	"results.reward_rep": {"tr": "İTİBAR", "en": "REP"},
	"results.reward_stars": {"tr": "YILDIZ", "en": "STARS"},
	"results.retry": {"tr": "TEKRAR", "en": "RETRY"},
	"results.garage": {"tr": "GARAJ", "en": "GARAGE"},
	"results.menu": {"tr": "MENÜ", "en": "MENU"},
	"results.replay": {"tr": "TEKRAR İZLE", "en": "REPLAY"},
	"replay.tag": {"tr": "TEKRAR", "en": "REPLAY"},
	"replay.pause": {"tr": "DURAKLAT", "en": "PAUSE"},
	"replay.play": {"tr": "OYNAT", "en": "PLAY"},
	"replay.again": {"tr": "BAŞTAN", "en": "AGAIN"},
	"replay.restart": {"tr": "BAŞA SAR", "en": "RESTART"},
	"replay.results": {"tr": "SONUÇLAR", "en": "RESULTS"},
	"pause.title": {"tr": "DURAKLATILDI", "en": "PAUSED"},
	"pause.resume": {"tr": "DEVAM ET", "en": "RESUME"},
	"pause.restart": {"tr": "YENİDEN BAŞLA", "en": "RESTART"},
	"pause.settings": {"tr": "AYARLAR", "en": "SETTINGS"},
	"pause.quit": {"tr": "MENÜYE DÖN", "en": "QUIT TO MENU"},
	"settings.title": {"tr": "AYARLAR", "en": "SETTINGS"},
	"settings.graphics": {"tr": "GRAFİK", "en": "GRAPHICS"},
	"settings.preset": {"tr": "KALİTE", "en": "QUALITY"},
	"settings.preset_low": {"tr": "DÜŞÜK", "en": "LOW"},
	"settings.preset_medium": {"tr": "ORTA", "en": "MEDIUM"},
	"settings.preset_high": {"tr": "YÜKSEK", "en": "HIGH"},
	"settings.dynres": {"tr": "DİNAMİK ÇÖZÜNÜRLÜK", "en": "DYNAMIC RESOLUTION"},
	"settings.audio": {"tr": "SES", "en": "AUDIO"},
	"settings.master": {"tr": "ANA SES", "en": "MASTER"},
	"settings.music": {"tr": "MÜZİK", "en": "MUSIC"},
	"settings.sfx": {"tr": "EFEKTLER", "en": "EFFECTS"},
	"settings.engine": {"tr": "MOTOR", "en": "ENGINE"},
	"settings.ui": {"tr": "ARAYÜZ SESLERİ", "en": "UI SOUNDS"},
	"settings.controls": {"tr": "KONTROLLER", "en": "CONTROLS"},
	"settings.steering": {"tr": "DİREKSİYON", "en": "STEERING"},
	"settings.steer_buttons": {"tr": "DÜĞMELER", "en": "BUTTONS"},
	"settings.steer_tilt": {"tr": "EĞME", "en": "TILT"},
	"settings.auto_accel": {"tr": "OTOMATİK GAZ", "en": "AUTO ACCELERATE"},
	"settings.haptics": {"tr": "TİTREŞİM", "en": "HAPTICS"},
	"settings.camera_shake": {"tr": "KAMERA SARSINTISI", "en": "CAMERA SHAKE"},
	"settings.language": {"tr": "DİL", "en": "LANGUAGE"},
	"settings.credits": {"tr": "EMEĞİ GEÇENLER", "en": "CREDITS"},
	"settings.lang_tr": {"tr": "TÜRKÇE", "en": "TÜRKÇE"},
	"settings.lang_en": {"tr": "ENGLISH", "en": "ENGLISH"},
	"settings.on": {"tr": "AÇIK", "en": "ON"},
	"settings.off": {"tr": "KAPALI", "en": "OFF"},
	"common.back": {"tr": "GERİ", "en": "BACK"},
	"results.next": {"tr": "SONRAKİ ETKİNLİK", "en": "NEXT EVENT"},
	"event.title": {"tr": "KARİYER", "en": "CAREER"},
	"event.subtitle": {"tr": "ARDEN BAY · DÜNYA TURU: İSTANBUL · %d / %d YILDIZ", "en": "ARDEN BAY · WORLD TOUR: ISTANBUL · %d / %d STARS"},
	"place.arden": {"tr": "ARDEN BAY", "en": "ARDEN BAY"},
	"place.maslak": {"tr": "MASLAK", "en": "MASLAK"},
	"place.bogaz": {"tr": "BOĞAZ", "en": "BOSPHORUS"},
	"place.ortakoy": {"tr": "ORTAKÖY", "en": "ORTAKÖY"},
	"tod.day": {"tr": "GÜNDÜZ", "en": "DAY"},
	"tod.sunset": {"tr": "GÜN BATIMI", "en": "SUNSET"},
	"tod.night": {"tr": "GECE", "en": "NIGHT"},
	"event.maslak_sprint.name": {"tr": "Maslak Sprinti", "en": "Maslak Sprint"},
	"event.ortakoy_night.name": {"tr": "Ortaköy Gecesi", "en": "Ortaköy Night"},
	"event.bogaz_circuit.name": {"tr": "Boğaz Turu", "en": "Bosphorus Circuit"},
	"event.maslak_night.name": {"tr": "Maslak Gecesi", "en": "Maslak Night"},
	"event.bogaz_final.name": {"tr": "Boğaz Finali", "en": "Bosphorus Final"},
	"event.start": {"tr": "BAŞLA", "en": "START"},
	"event.locked": {"tr": "KİLİTLİ", "en": "LOCKED"},
	"event.locked_hint": {"tr": "ÖNCEKİ ETKİNLİKTE 1 YILDIZ KAZAN", "en": "EARN 1 STAR ON THE PREVIOUS EVENT"},
	"event.laps": {"tr": "TUR", "en": "LAPS"},
	"event.rivals": {"tr": "RAKİP", "en": "RIVALS"},
	"event.rival": {"tr": "RAKİP", "en": "RIVAL"},
	"event.ai": {"tr": "RAKİP SEVİYESİ", "en": "RIVAL LEVEL"},
	"event.win_reward": {"tr": "BİRİNCİLİK ÖDÜLÜ", "en": "WINNER PAYS"},
	"event.best": {"tr": "EN İYİ SÜRE", "en": "BEST TIME"},
	"event.level_1": {"tr": "KOLAY", "en": "EASY"},
	"event.level_2": {"tr": "ORTA", "en": "MEDIUM"},
	"event.level_3": {"tr": "ZOR", "en": "HARD"},
	"event.level_4": {"tr": "ÇOK ZOR", "en": "BRUTAL"},
	"event.rule_win": {"tr": "1. SIRA · 3 YILDIZ", "en": "1ST PLACE · 3 STARS"},
	"event.rule_podium": {"tr": "İLK 3 · 2 YILDIZ", "en": "TOP 3 · 2 STARS"},
	"event.rule_finish": {"tr": "BİTİR · 1 YILDIZ", "en": "FINISH · 1 STAR"},
	"event.rule_time": {"tr": "%s ALTI · %d %s", "en": "UNDER %s · %d %s"},
	"event.lap": {"tr": "TUR", "en": "LAP"},
	"event.star": {"tr": "YILDIZ", "en": "STAR"},
	"event.stars": {"tr": "YILDIZ", "en": "STARS"},
	"event.wharf_sprint.name": {"tr": "Rıhtım Sprinti", "en": "Wharf Sprint"},
	"event.neon_strip_circuit.name": {"tr": "Neon Şerit Turu", "en": "Neon Strip Circuit"},
	"event.midnight_time_trial.name": {"tr": "Gece Yarısı Zaman Turu", "en": "Midnight Time Trial"},
	"event.overpass_duel.name": {"tr": "Üst Geçit Düellosu", "en": "Overpass Duel"},
	"event.harbour_run.name": {"tr": "Liman Koşusu", "en": "Harbour Run"},
	"event.syndicate_final.name": {"tr": "Sendika Finali", "en": "Syndicate Final"},
	"garage.class_street": {"tr": "SOKAK SINIFI", "en": "STREET CLASS"},
	"garage.hint": {"tr": "ARABAYI DÖNDÜRMEK İÇİN SÜRÜKLE", "en": "DRAG TO ROTATE THE CAR"},
	"garage.cash": {"tr": "NAKİT", "en": "CASH"},
	"garage.money": {"tr": "%d TL", "en": "$%d"},
	"garage.stat_speed": {"tr": "EN YÜKSEK HIZ", "en": "TOP SPEED"},
	"garage.stat_accel": {"tr": "HIZLANMA", "en": "ACCELERATION"},
	"garage.stat_handling": {"tr": "YOL TUTUŞ", "en": "HANDLING"},
	"garage.stat_nitro": {"tr": "NİTRO", "en": "NITRO"},
	"garage.tab_paint": {"tr": "BOYA", "en": "PAINT"},
	"garage.tab_rims": {"tr": "JANT", "en": "RIMS"},
	"garage.tab_upgrades": {"tr": "YÜKSELTME", "en": "UPGRADES"},
	"garage.hue": {"tr": "TON / PARLAKLIK", "en": "HUE / VALUE"},
	"garage.rim_gunmetal": {"tr": "ZIRH GRİ", "en": "GUNMETAL"},
	"garage.rim_silver": {"tr": "GÜMÜŞ", "en": "SILVER"},
	"garage.rim_graphite": {"tr": "GRAFİT", "en": "GRAPHITE"},
	"garage.rim_chrome": {"tr": "KROM", "en": "CHROME"},
	"garage.rim_white": {"tr": "BEYAZ", "en": "WHITE"},
	"garage.rim_bronze": {"tr": "BRONZ", "en": "BRONZE"},
	"garage.part_engine": {"tr": "MOTOR", "en": "ENGINE"},
	"garage.part_tires": {"tr": "LASTİK", "en": "TYRES"},
	"garage.part_nitro": {"tr": "NİTRO", "en": "NITRO"},
	"garage.part_weight": {"tr": "AĞIRLIK", "en": "WEIGHT"},
	"garage.buy": {"tr": "SATIN AL", "en": "BUY"},
	"garage.max": {"tr": "MAKS", "en": "MAX"},
	"garage.price": {"tr": "FİYAT", "en": "PRICE"},
	"garage.view_front": {"tr": "ÖN", "en": "FRONT"},
	"garage.view_side": {"tr": "YAN", "en": "SIDE"},
	"garage.view_rear": {"tr": "ARKA ÜÇ ÇEYREK", "en": "REAR 3/4"},
	"garage.view_overview": {"tr": "GENEL", "en": "OVERVIEW"},
	"garage.max_reached": {"tr": "EN YÜKSEK SEVİYE", "en": "MAX LEVEL REACHED"},
	"garage.upgraded": {"tr": "YÜKSELTİLDİ", "en": "UPGRADED"},
	"garage.not_enough": {"tr": "YETERSİZ NAKİT", "en": "NOT ENOUGH CASH"},
}

const ORDINAL_SUFFIX_KEYS: Dictionary = {1: "ord.st", 2: "ord.nd", 3: "ord.rd"}


## Current language's text for key. Falls back to English, then to the key itself.
static func t(key: String) -> String:
	if not DICT.has(key):
		push_warning("I18n: unknown key " + key)
		return key
	var entry: Dictionary = DICT[key]
	var lang: String = Settings.language
	return str(entry.get(lang, entry.get("en", key)))


static func has_key(key: String) -> bool:
	return DICT.has(key)


static func all_keys() -> Array:
	return DICT.keys()


## Ordinal suffix for a 1-based place: "ST", "ND", "RD", "TH" in English, "." in Turkish.
static func ordinal(n: int) -> String:
	if Settings.language == "tr":
		return t("ord.st")
	var tens: int = n % 100
	if tens >= 11 and tens <= 13:
		return t("ord.th")
	var one: int = n % 10
	if ORDINAL_SUFFIX_KEYS.has(one):
		return t(ORDINAL_SUFFIX_KEYS[one])
	return t("ord.th")
