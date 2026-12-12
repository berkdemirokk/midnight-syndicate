class_name GarageText
extends RefCounted
## TR and EN strings for the car shop. i18n.gd belongs to another change: to merge, copy DICT into I18n.DICT and
## replace GarageText.t(...) with I18n.t(...). Languages without an entry (ca) fall back to English. Until then t() falls back to I18n for every other key.

const DICT: Dictionary = {
	"garage.collection_short": {"tr": "KOLEKSİYON", "en": "COLLECTION", "es": "COLECCIÓN"},
	"garage.finish": {"tr": "KAPLAMA", "en": "FINISH", "es": "ACABADO"},
	"garage.finish_gloss": {"tr": "PARLAK", "en": "GLOSS", "es": "BRILLO"},
	"garage.finish_metallic": {"tr": "METALİK", "en": "METALLIC", "es": "METALIZADO"},
	"garage.finish_matte": {"tr": "MAT", "en": "MATTE", "es": "MATE"},
	"garage.modify_all": {"tr": "MODİFİYE ET", "en": "MODIFY", "es": "MODIFICAR"},
	"garage.modify": {"tr": "GÖRÜNÜM", "en": "VISUAL", "es": "ASPECTO"},
	"garage.stat_accel_short": {"tr": "HIZLANMA", "en": "ACCEL", "es": "ACELER."},
	"garage.stat_speed_short": {"tr": "MAKS. HIZ", "en": "TOP SPEED", "es": "VEL. MÁX."},
	"garage.class_hatch": {"tr": "SICAK HATCH", "en": "HOT HATCH", "es": "HATCH DEPORTIVO"},
	"garage.class_classic": {"tr": "KLASİK TUNING", "en": "CLASSIC TUNER", "es": "CLÁSICO TUNING"},
	"garage.class_heritage": {"tr": "1930'LARIN KLASİĞİ", "en": "1930s CLASSIC", "es": "CLÁSICO DE LOS AÑOS 30"},
	"garage.class_muscle": {"tr": "MUSCLE", "en": "MUSCLE", "es": "MUSCLE"},
	"garage.class_gt": {"tr": "GT", "en": "GT", "es": "GT"},
	"garage.class_sport": {"tr": "SPOR", "en": "SPORTS CAR", "es": "DEPORTIVO"},
	"garage.class_super": {"tr": "SÜPER SPOR", "en": "SUPERCAR", "es": "SUPERDEPORTIVO"},
	"garage.class_hyper": {"tr": "HİPER SPOR", "en": "HYPERCAR", "es": "HIPERDEPORTIVO"},
	"garage.car_buy": {"tr": "SATIN AL  %s", "en": "BUY  %s", "es": "COMPRAR  %s", "ca": "COMPRAR  %s"},  ## %s is RaceHUD.money(price): the currency mark and grouping follow the language
	"garage.car_select": {"tr": "SEÇ", "en": "SELECT", "es": "ELEGIR"},
	"garage.car_selected": {"tr": "SEÇİLİ", "en": "SELECTED", "es": "ELEGIDO"},
	"garage.car_rep_need": {"tr": "%d İTİBAR GEREKLİ", "en": "%d REP NEEDED", "es": "%d REPUTACIÓN NECESARIA"},
	"garage.car_rep": {"tr": "KİLİTLİ · %d İTİBAR", "en": "LOCKED · %d REP", "es": "BLOQUEADO · %d REP"},
	"garage.car_bought": {"tr": "ARAÇ ALINDI", "en": "CAR PURCHASED", "es": "COCHE COMPRADO"},
	"garage.car_not_owned": {"tr": "ÖNCE ARACI AL", "en": "BUY THE CAR FIRST", "es": "COMPRA EL COCHE ANTES"},
	"garage.car_selected_msg": {"tr": "ARAÇ SEÇİLDİ", "en": "CAR SELECTED", "es": "COCHE ELEGIDO"},
	"garage.not_enough_car": {"tr": "YETERSİZ NAKİT", "en": "NOT ENOUGH CASH", "es": "EFECTIVO INSUFICIENTE"},
}


static func t(key: String) -> String:
	if not DICT.has(key):
		return I18n.t(key)
	var entry: Dictionary = DICT[key]
	return str(entry.get(Settings.language, entry.get("en", key)))
