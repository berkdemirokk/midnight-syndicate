class_name GarageText
extends RefCounted
## TR and EN strings for the car shop. i18n.gd belongs to another change: to merge, copy DICT into I18n.DICT and
## replace GarageText.t(...) with I18n.t(...). Languages without an entry fall back to English. Until then t() falls back to I18n for every other key.

const DICT: Dictionary = {
	"garage.unit_mu": {"tr": "µ", "en": "µ", "es": "µ", "ca": "µ"},  ## grip is a friction coefficient: the label already says grip
	"garage.bars_note": {"tr": "ÇUBUK: TÜM ARAÇLARA GÖRE", "en": "BAR: VS. ALL CARS", "es": "BARRA: FRENTE A TODOS", "ca": "BARRA: VS. TOTS ELS COTXES"},
	"garage.collection_short": {"tr": "KOLEKSİYON", "en": "COLLECTION", "es": "COLECCIÓN", "ca": "COL·LECCIÓ"},
	"garage.finish": {"tr": "KAPLAMA", "en": "FINISH", "es": "ACABADO", "ca": "ACABAT"},
	"garage.finish_gloss": {"tr": "PARLAK", "en": "GLOSS", "es": "BRILLO", "ca": "BRILLANT"},
	"garage.finish_metallic": {"tr": "METALİK", "en": "METALLIC", "es": "METALIZADO", "ca": "METAL·LITZAT"},
	"garage.finish_matte": {"tr": "MAT", "en": "MATTE", "es": "MATE", "ca": "MAT"},
	"garage.modify_all": {"tr": "MODİFİYE ET", "en": "MODIFY", "es": "MODIFICAR", "ca": "MODIFICAR"},
	"garage.modify": {"tr": "GÖRÜNÜM", "en": "VISUAL", "es": "ASPECTO", "ca": "ASPECTE"},
	"garage.stat_accel_short": {"tr": "HIZLANMA", "en": "ACCEL", "es": "ACELER.", "ca": "ACCELER."},
	"garage.stat_speed_short": {"tr": "HIZ", "en": "SPEED", "es": "VEL.", "ca": "VEL."},
	"garage.class_hatch": {"tr": "SICAK HATCH", "en": "HOT HATCH", "es": "HATCH DEPORTIVO", "ca": "HATCH ESPORTIU"},
	"garage.class_classic": {"tr": "KLASİK TUNING", "en": "CLASSIC TUNER", "es": "CLÁSICO TUNING", "ca": "CLÀSSIC TUNING"},
	"garage.class_heritage": {"tr": "1930'LARIN KLASİĞİ", "en": "1930s CLASSIC", "es": "CLÁSICO DE LOS AÑOS 30", "ca": "CLÀSSIC DELS ANYS 30"},
	"garage.class_muscle": {"tr": "MUSCLE", "en": "MUSCLE", "es": "MUSCLE", "ca": "MUSCLE"},
	"garage.class_gt": {"tr": "GT", "en": "GT", "es": "GT", "ca": "GT"},
	"garage.class_sport": {"tr": "SPOR", "en": "SPORTS CAR", "es": "DEPORTIVO", "ca": "ESPORTIU"},
	"garage.class_super": {"tr": "SÜPER SPOR", "en": "SUPERCAR", "es": "SUPERDEPORTIVO", "ca": "SUPERESPORTIU"},
	"garage.class_hyper": {"tr": "HİPER SPOR", "en": "HYPERCAR", "es": "HIPERDEPORTIVO", "ca": "HIPERESPORTIU"},
	"garage.car_buy": {"tr": "SATIN AL  %s", "en": "BUY  %s", "es": "COMPRAR  %s", "ca": "COMPRAR  %s"},  ## %s is RaceHUD.money(price): the currency mark and grouping follow the language
	"garage.car_select": {"tr": "SEÇ", "en": "SELECT", "es": "ELEGIR", "ca": "TRIAR"},
	"garage.car_selected": {"tr": "SEÇİLİ", "en": "SELECTED", "es": "ELEGIDO", "ca": "TRIAT"},
	"garage.car_rep_need": {"tr": "%d İTİBAR GEREKLİ", "en": "%d REP NEEDED", "es": "%d REPUTACIÓN NECESARIA", "ca": "%d REPUTACIÓ NECESSÀRIA"},
	"garage.car_rep": {"tr": "KİLİTLİ · %d İTİBAR", "en": "LOCKED · %d REP", "es": "BLOQUEADO · %d REP", "ca": "BLOQUEJAT · %d REP"},
	"garage.car_bought": {"tr": "ARAÇ ALINDI", "en": "CAR PURCHASED", "es": "COCHE COMPRADO", "ca": "COTXE COMPRAT"},
	"garage.car_not_owned": {"tr": "ÖNCE ARACI AL", "en": "BUY THE CAR FIRST", "es": "COMPRA EL COCHE ANTES", "ca": "COMPRA EL COTXE ABANS"},
	"garage.car_selected_msg": {"tr": "ARAÇ SEÇİLDİ", "en": "CAR SELECTED", "es": "COCHE ELEGIDO", "ca": "COTXE TRIAT"},
	"garage.not_enough_car": {"tr": "YETERSİZ NAKİT", "en": "NOT ENOUGH CASH", "es": "EFECTIVO INSUFICIENTE", "ca": "EFECTIU INSUFICIENT"},
}


static func t(key: String) -> String:
	if not DICT.has(key):
		return I18n.t(key)
	var entry: Dictionary = DICT[key]
	return str(entry.get(Settings.language, entry.get("en", key)))
