extends Node

## Localization Manager - Singleton
## 
## Manages multi-language support for the game.
## Supports: English, Portuguese, Mandarin Chinese, Spanish, French, German, Japanese
## 
## Features:
## - Dynamic language switching
## - Text translation with fallback
## - Font management per language
## - RTL support (if needed in future)
## - Number/date formatting per locale

signal language_changed(new_language: String, old_language: String)
signal translation_loaded(language: String)

# Supported languages
enum Language {
	ENGLISH,      # en
	PORTUGUESE,   # pt
	MANDARIN,     # zh-CN
	SPANISH,      # es
	FRENCH,       # fr
	GERMAN,       # de
	JAPANESE      # ja
}

const SUPPORTED_LANGUAGES = {
	Language.ENGLISH: "en",
	Language.PORTUGUESE: "pt",
	Language.MANDARIN: "zh_CN",
	Language.SPANISH: "es",
	Language.FRENCH: "fr",
	Language.GERMAN: "de",
	Language.JAPANESE: "ja"
}

const LANGUAGE_NAMES = {
	Language.ENGLISH: "English",
	Language.PORTUGUESE: "Português",
	Language.MANDARIN: "中文",
	Language.SPANISH: "Español",
	Language.FRENCH: "Français",
	Language.GERMAN: "Deutsch",
	Language.JAPANESE: "日本語"
}

# Font configurations per language
const FONT_CONFIGS = {
	Language.ENGLISH: {
		"font": "res://assets/fonts/Fantasy_Tlandia-Regular.ttf",
		"font_size": 18,
		"line_height": 1.2
	},
	Language.PORTUGUESE: {
		"font": "res://assets/fonts/Fantasy_Tlandia-Regular.ttf",
		"font_size": 18,
		"line_height": 1.2
	},
	Language.SPANISH: {
		"font": "res://assets/fonts/Fantasy_Tlandia-Regular.ttf",
		"font_size": 18,
		"line_height": 1.2
	},
	Language.FRENCH: {
		"font": "res://assets/fonts/Fantasy_Tlandia-Regular.ttf",
		"font_size": 18,
		"line_height": 1.2
	},
	Language.GERMAN: {
		"font": "res://assets/fonts/Fantasy_Tlandia-Regular.ttf",
		"font_size": 18,
		"line_height": 1.2
	},
	Language.MANDARIN: {
		"font": "res://assets/fonts/NotoSansSC-Regular.ttf",
		"font_size": 20,
		"line_height": 1.4
	},
	Language.JAPANESE: {
		"font": "res://assets/fonts/NotoSansJP-Regular.ttf",
		"font_size": 20,
		"line_height": 1.4
	}
}

var current_language: Language = Language.ENGLISH
var translations: Dictionary = {}
var fallback_translations: Dictionary = {}
var is_initialized: bool = false

func _ready() -> void:
	initialize()

func initialize() -> void:
	if is_initialized:
		return
	
	print("[LocalizationManager] Initializing localization system...")
	load_fallback_translations()
	
	# Try to load system locale or default to English
	var system_locale = OS.get_locale_language()
	var detected_language = _detect_language_from_locale(system_locale)
	
	if detected_language != Language.ENGLISH:
		print("[LocalizationManager] Detected system locale: %s, attempting to load..." % system_locale)
	
	load_language(detected_language)
	is_initialized = true
	print("[LocalizationManager] Localization system ready. Current language: %s" % LANGUAGE_NAMES[current_language])

func _detect_language_from_locale(locale: String) -> Language:
	"""Detect language from system locale string"""
	locale = locale.to_lower()
	
	if locale in ["pt", "pt_br", "pt_pt"]:
		return Language.PORTUGUESE
	elif locale in ["zh", "zh_cn", "zh_tw", "zh_hk"]:
		return Language.MANDARIN
	elif locale in ["es", "es_es", "es_mx", "es_ar"]:
		return Language.SPANISH
	elif locale in ["fr", "fr_fr", "fr_ca"]:
		return Language.FRENCH
	elif locale in ["de", "de_de", "de_at", "de_ch"]:
		return Language.GERMAN
	elif locale in ["ja", "ja_jp"]:
		return Language.JAPANESE
	else:
		return Language.ENGLISH

func load_fallback_translations() -> void:
	# Load English as fallback (always available)
	fallback_translations = _get_english_translations()
	print("[LocalizationManager] Fallback translations (English) loaded.")

func load_language(language: Language) -> bool:
	var lang_code = SUPPORTED_LANGUAGES.get(language, "en")
	var translation_path = "res://resources/translations/%s.translation" % lang_code
	
	# Clear current translations and load fallback first
	translations.clear()
	
	if ResourceLoader.exists(translation_path):
		var translation_resource = load(translation_path)
		if translation_resource and translation_resource is TranslationResource:
			var loaded_translations = translation_resource.get_translations()
			if not loaded_translations.is_empty():
				translations.merge(loaded_translations, true)
		
		current_language = language
		
		# Merge with fallback for any missing keys
		for key in fallback_translations:
			if not translations.has(key):
				translations[key] = fallback_translations[key]
		
		language_changed.emit(LANGUAGE_NAMES[language], LANGUAGE_NAMES.get(get_previous_language(), "English"))
		translation_loaded.emit(lang_code)
		print("[LocalizationManager] Loaded language: %s (%s) - %d keys" % [LANGUAGE_NAMES[language], lang_code, translations.size()])
		return true
	else:
		print("[LocalizationManager] Translation file not found: %s. Using fallback." % translation_path)
		translations = fallback_translations.duplicate(true)
		current_language = language
	
	return false

func get_previous_language() -> Language:
	for lang in SUPPORTED_LANGUAGES.keys():
		if SUPPORTED_LANGUAGES[lang] == "en":
			return lang
	return Language.ENGLISH

func t(key: String, params: Dictionary = {}) -> String:
	var text = translations.get(key, fallback_translations.get(key, key))
	
	# If key not found in either, return the key itself wrapped in brackets for debugging
	if text == key and key != "":
		push_warning("[LocalizationManager] Missing translation key: '%s' in language '%s'" % [key, LANGUAGE_NAMES.get(current_language, "Unknown")])
	
	# Replace parameters with improved handling
	for param_key in params:
		var placeholder = "{%s}" % param_key
		var replacement = str(params[param_key])
		text = text.replace(placeholder, replacement)
	
	return text.strip_edges()

func tr(key: String) -> String:
	"""Shorthand for t() method - translates a key without parameters"""
	return t(key)

func tn(key_singular: String, key_plural: String, count: int) -> String:
	"""Translate with pluralization support"""
	if count == 1 or count == 0:
		return t(key_singular, {"count": count})
	else:
		return t(key_plural, {"count": count})

func get_language_name(language: Language) -> String:
	return LANGUAGE_NAMES.get(language, "Unknown")

func get_language_code(language: Language) -> String:
	return SUPPORTED_LANGUAGES.get(language, "en")

func get_font_config(language: Language) -> Dictionary:
	return FONT_CONFIGS.get(language, FONT_CONFIGS[Language.ENGLISH])

func apply_font_to_control(control: Control, language: Language = current_language) -> void:
	var font_config = get_font_config(language)
	
	if control is Label or control is Button or control is LineEdit:
		var font = load(font_config["font"]) if ResourceLoader.exists(font_config["font"]) else null
		if font:
			control.add_theme_font_override("font", font)
			control.add_theme_font_size_override("font_size", font_config["font_size"])
	
	if control is RichTextLabel:
		var font = load(font_config["font"]) if ResourceLoader.exists(font_config["font"]) else null
		if font:
			control.add_theme_font_override("normal_font", font)
			control.add_theme_font_size_override("normal_font_size", font_config["font_size"])

func set_language(language: Language) -> void:
	if current_language == language:
		return
	
	var old_language = current_language
	load_language(language)
	
	# Emit signal for UI updates
	language_changed.emit(LANGUAGE_NAMES[language], LANGUAGE_NAMES[old_language])

func get_available_languages() -> Array:
	return SUPPORTED_LANGUAGES.keys()

func get_all_language_names() -> Dictionary:
	return LANGUAGE_NAMES.duplicate()

# Translation data
func _get_english_translations() -> Dictionary:
	return {
		# Main Menu
		"main_menu_title": "Arcanum Infinitum",
		"main_menu_subtitle": "The Omniversal Chronicles",
		"new_game": "New Game",
		"continue_game": "Continue",
		"load_game": "Load Game",
		"save_game": "Save Game",
		"settings": "Settings",
		"credits": "Credits",
		"quit": "Quit",
		
		# Settings
		"settings_title": "Settings",
		"graphics": "Graphics",
		"audio": "Audio",
		"gameplay": "Gameplay",
		"language": "Language",
		"master_volume": "Master Volume",
		"music_volume": "Music Volume",
		"sfx_volume": "SFX Volume",
		"voice_volume": "Voice Volume",
		"fullscreen": "Fullscreen",
		"vsync": "V-Sync",
		"resolution": "Resolution",
		"apply": "Apply",
		"cancel": "Cancel",
		"default": "Default",
		
		# Gameplay
		"difficulty": "Difficulty",
		"easy": "Easy",
		"normal": "Normal",
		"hard": "Hard",
		"nightmare": "Nightmare",
		"text_speed": "Text Speed",
		"slow": "Slow",
		"medium": "Medium",
		"fast": "Fast",
		
		# Combat
		"combat_mode": "Combat Mode",
		"attack": "Attack",
		"defend": "Defend",
		"magic": "Magic",
		"items": "Items",
		"flee": "Flee",
		"turn": "Turn",
		"enemy_turn": "Enemy Turn",
		"victory": "Victory!",
		"defeat": "Defeat...",
		"experience_gained": "Experience Gained",
		"gold_found": "Gold Found",
		
		# Character
		"character": "Character",
		"inventory": "Inventory",
		"skills": "Skills",
		"spells": "Spells",
		"equipment": "Equipment",
		"status": "Status",
		"level": "Level",
		"health": "Health",
		"mana": "Mana",
		"stamina": "Stamina",
		"strength": "Strength",
		"dexterity": "Dexterity",
		"intelligence": "Intelligence",
		"wisdom": "Wisdom",
		"constitution": "Constitution",
		"charisma": "Charisma",
		
		# Items
		"weapon": "Weapon",
		"armor": "Armor",
		"accessory": "Accessory",
		"consumable": "Consumable",
		"material": "Material",
		"quest_item": "Quest Item",
		"equip": "Equip",
		"unequip": "Unequip",
		"use": "Use",
		"drop": "Drop",
		"sell": "Sell",
		"value": "Value",
		"weight": "Weight",
		"description": "Description",
		
		# Dialogue
		"dialogue_continue": "[Click to continue]",
		"npc_greeting": "Greetings, traveler!",
		"npc_farewell": "Safe travels!",
		"quest_accepted": "Quest Accepted!",
		"quest_completed": "Quest Completed!",
		"quest_failed": "Quest Failed",
		
		# World
		"material_plane": "Material Plane",
		"ethereal_plane": "Ethereal Plane",
		"shadow_plane": "Shadow Plane",
		"fire_plane": "Fire Plane",
		"water_plane": "Water Plane",
		"earth_plane": "Earth Plane",
		"air_plane": "Air Plane",
		"celestial_plane": "Celestial Plane",
		"fiendish_plane": "Fiendish Plane",
		"astral_plane": "Astral Plane",
		"temporal_plane": "Temporal Plane",
		"dream_plane": "Dream Plane",
		"the_void": "The Void",
		
		# System
		"loading": "Loading...",
		"saving": "Saving...",
		"paused": "Paused",
		"game_over": "Game Over",
		"press_any_key": "Press Any Key",
		"confirm": "Confirm",
		"back": "Back",
		"yes": "Yes",
		"no": "No",
		"ok": "OK",
		"close": "Close",
		
		# Notifications
		"item_acquired": "Item Acquired: {item}",
		"spell_learned": "Spell Learned: {spell}",
		"level_up": "Level Up! You are now level {level}",
		"area_discovered": "Area Discovered: {area}",
		"achievement_unlocked": "Achievement Unlocked: {achievement}",
		
		# Time
		"day": "Day",
		"night": "Night",
		"dawn": "Dawn",
		"dusk": "Dusk",
		"morning": "Morning",
		"afternoon": "Afternoon",
		"midnight": "Midnight",
		"noon": "Noon",
		
		# Miscellaneous
		"unknown": "Unknown",
		"empty": "Empty",
		"none": "None",
		"error": "Error",
		"warning": "Warning",
		"info": "Information",
		"success": "Success",
		"failure": "Failure"
	}

func _get_portuguese_translations() -> Dictionary:
	return {
		"main_menu_title": "Arcanum Infinitum",
		"main_menu_subtitle": "As Crônicas Omniversais",
		"new_game": "Novo Jogo",
		"continue_game": "Continuar",
		"load_game": "Carregar Jogo",
		"save_game": "Guardar Jogo",
		"settings": "Definições",
		"credits": "Créditos",
		"quit": "Sair",
		"settings_title": "Definições",
		"graphics": "Gráficos",
		"audio": "Áudio",
		"gameplay": "Jogabilidade",
		"language": "Idioma",
		"master_volume": "Volume Geral",
		"music_volume": "Música",
		"sfx_volume": "Efeitos Sonoros",
		"voice_volume": "Vozes",
		"fullscreen": "Ecrã Inteiro",
		"vsync": "V-Sync",
		"resolution": "Resolução",
		"apply": "Aplicar",
		"cancel": "Cancelar",
		"default": "Padrão",
		"difficulty": "Dificuldade",
		"easy": "Fácil",
		"normal": "Normal",
		"hard": "Difícil",
		"nightmare": "Pesadelo",
		"attack": "Atacar",
		"defend": "Defender",
		"magic": "Magia",
		"items": "Itens",
		"flee": "Fugir",
		"victory": "Vitória!",
		"defeat": "Derrota...",
		"character": "Personagem",
		"inventory": "Inventário",
		"skills": "Habilidades",
		"spells": "Feitiços",
		"equipment": "Equipamento",
		"status": "Estado",
		"level": "Nível",
		"health": "Saúde",
		"mana": "Mana",
		"stamina": "Estamina",
		"strength": "Força",
		"dexterity": "Destreza",
		"intelligence": "Inteligência",
		"wisdom": "Sabedoria",
		"constitution": "Constituição",
		"charisma": "Carisma",
		"weapon": "Arma",
		"armor": "Armadura",
		"accessory": "Acessório",
		"consumable": "Consumível",
		"material": "Material",
		"quest_item": "Item de Missão",
		"equip": "Equipar",
		"unequip": "Desequipar",
		"use": "Usar",
		"drop": "Largar",
		"sell": "Vender",
		"value": "Valor",
		"weight": "Peso",
		"description": "Descrição",
		"loading": "A Carregar...",
		"saving": "A Guardar...",
		"paused": "Em Pausa",
		"game_over": "Fim de Jogo",
		"press_any_key": "Prima Qualquer Tecla",
		"confirm": "Confirmar",
		"back": "Voltar",
		"yes": "Sim",
		"no": "Não",
		"ok": "OK",
		"close": "Fechar"
	}

func _get_mandarin_translations() -> Dictionary:
	return {
		"main_menu_title": "无限奥秘",
		"main_menu_subtitle": "全能宇宙编年史",
		"new_game": "新游戏",
		"continue_game": "继续",
		"load_game": "加载游戏",
		"save_game": "保存游戏",
		"settings": "设置",
		"credits": "制作人员",
		"quit": "退出",
		"settings_title": "设置",
		"graphics": "图形",
		"audio": "音频",
		"gameplay": "游戏性",
		"language": "语言",
		"master_volume": "主音量",
		"music_volume": "音乐音量",
		"sfx_volume": "音效音量",
		"voice_volume": "语音音量",
		"fullscreen": "全屏",
		"resolution": "分辨率",
		"apply": "应用",
		"cancel": "取消",
		"difficulty": "难度",
		"easy": "简单",
		"normal": "普通",
		"hard": "困难",
		"attack": "攻击",
		"defend": "防御",
		"magic": "魔法",
		"items": "物品",
		"flee": "逃跑",
		"victory": "胜利！",
		"defeat": "失败...",
		"character": "角色",
		"inventory": "库存",
		"skills": "技能",
		"spells": "法术",
		"equipment": "装备",
		"level": "等级",
		"health": "生命",
		"mana": "法力",
		"strength": "力量",
		"dexterity": "敏捷",
		"intelligence": "智力",
		"wisdom": "智慧",
		"loading": "加载中...",
		"saving": "保存中...",
		"paused": "已暂停",
		"game_over": "游戏结束",
		"confirm": "确认",
		"back": "返回",
		"yes": "是",
		"no": "否",
		"ok": "确定"
	}

func _get_spanish_translations() -> Dictionary:
	return {
		"main_menu_title": "Arcanum Infinitum",
		"main_menu_subtitle": "Las Crónicas Omniversales",
		"new_game": "Nuevo Juego",
		"continue_game": "Continuar",
		"load_game": "Cargar Juego",
		"save_game": "Guardar Juego",
		"settings": "Configuración",
		"credits": "Créditos",
		"quit": "Salir",
		"settings_title": "Configuración",
		"graphics": "Gráficos",
		"audio": "Audio",
		"gameplay": "Jugabilidad",
		"language": "Idioma",
		"master_volume": "Volumen Principal",
		"music_volume": "Música",
		"sfx_volume": "Efectos de Sonido",
		"voice_volume": "Voces",
		"fullscreen": "Pantalla Completa",
		"resolution": "Resolución",
		"apply": "Aplicar",
		"cancel": "Cancelar",
		"difficulty": "Dificultad",
		"easy": "Fácil",
		"normal": "Normal",
		"hard": "Difícil",
		"attack": "Atacar",
		"defend": "Defender",
		"magic": "Magia",
		"items": "Objetos",
		"flee": "Huir",
		"victory": "¡Victoria!",
		"defeat": "Derrota...",
		"character": "Personaje",
		"inventory": "Inventario",
		"skills": "Habilidades",
		"spells": "Hechizos",
		"equipment": "Equipo",
		"level": "Nivel",
		"health": "Salud",
		"mana": "Maná",
		"strength": "Fuerza",
		"dexterity": "Destreza",
		"intelligence": "Inteligencia",
		"wisdom": "Sabiduría",
		"loading": "Cargando...",
		"saving": "Guardando...",
		"paused": "Pausado",
		"game_over": "Fin del Juego",
		"confirm": "Confirmar",
		"back": "Volver",
		"yes": "Sí",
		"no": "No",
		"ok": "Aceptar"
	}

func _get_french_translations() -> Dictionary:
	return {
		"main_menu_title": "Arcanum Infinitum",
		"main_menu_subtitle": "Les Chroniques Omniverselles",
		"new_game": "Nouveau Jeu",
		"continue_game": "Continuer",
		"load_game": "Charger",
		"save_game": "Sauvegarder",
		"settings": "Paramètres",
		"credits": "Crédits",
		"quit": "Quitter",
		"settings_title": "Paramètres",
		"graphics": "Graphismes",
		"audio": "Audio",
		"gameplay": "Jeu",
		"language": "Langue",
		"master_volume": "Volume Principal",
		"music_volume": "Musique",
		"sfx_volume": "Effets Sonores",
		"voice_volume": "Voix",
		"fullscreen": "Plein Écran",
		"resolution": "Résolution",
		"apply": "Appliquer",
		"cancel": "Annuler",
		"difficulty": "Difficulté",
		"easy": "Facile",
		"normal": "Normal",
		"hard": "Difficile",
		"attack": "Attaquer",
		"defend": "Défendre",
		"magic": "Magie",
		"items": "Objets",
		"flee": "Fuir",
		"victory": "Victoire !",
		"defeat": "Défaite...",
		"character": "Personnage",
		"inventory": "Inventaire",
		"skills": "Compétences",
		"spells": "Sorts",
		"equipment": "Équipement",
		"level": "Niveau",
		"health": "Santé",
		"mana": "Mana",
		"strength": "Force",
		"dexterity": "Dextérité",
		"intelligence": "Intelligence",
		"wisdom": "Sagesse",
		"loading": "Chargement...",
		"saving": "Sauvegarde...",
		"paused": "Pause",
		"game_over": "Partie Terminée",
		"confirm": "Confirmer",
		"back": "Retour",
		"yes": "Oui",
		"no": "Non",
		"ok": "OK"
	}

func _get_german_translations() -> Dictionary:
	return {
		"main_menu_title": "Arcanum Infinitum",
		"main_menu_subtitle": "Die Omniversellen Chroniken",
		"new_game": "Neues Spiel",
		"continue_game": "Fortsetzen",
		"load_game": "Spiel Laden",
		"save_game": "Speichern",
		"settings": "Einstellungen",
		"credits": "Credits",
		"quit": "Beenden",
		"settings_title": "Einstellungen",
		"graphics": "Grafik",
		"audio": "Audio",
		"gameplay": "Spiel",
		"language": "Sprache",
		"master_volume": "Gesamtlautstärke",
		"music_volume": "Musik",
		"sfx_volume": "Effekte",
		"voice_volume": "Stimmen",
		"fullscreen": "Vollbild",
		"resolution": "Auflösung",
		"apply": "Anwenden",
		"cancel": "Abbrechen",
		"difficulty": "Schwierigkeit",
		"easy": "Einfach",
		"normal": "Normal",
		"hard": "Schwer",
		"attack": "Angreifen",
		"defend": "Verteidigen",
		"magic": "Magie",
		"items": "Gegenstände",
		"flee": "Fliehen",
		"victory": "Sieg!",
		"defeat": "Niederlage...",
		"character": "Charakter",
		"inventory": "Inventar",
		"skills": "Fähigkeiten",
		"spells": "Zauber",
		"equipment": "Ausrüstung",
		"level": "Stufe",
		"health": "Gesundheit",
		"mana": "Mana",
		"strength": "Stärke",
		"dexterity": "Geschicklichkeit",
		"intelligence": "Intelligenz",
		"wisdom": "Weisheit",
		"loading": "Laden...",
		"saving": "Speichern...",
		"paused": "Pausiert",
		"game_over": "Spiel Vorbei",
		"confirm": "Bestätigen",
		"back": "Zurück",
		"yes": "Ja",
		"no": "Nein",
		"ok": "OK"
	}

func _get_japanese_translations() -> Dictionary:
	return {
		"main_menu_title": "アルカヌム・インフィニトゥム",
		"main_menu_subtitle": "オムニバーサル・クロニクルズ",
		"new_game": "新しいゲーム",
		"continue_game": "続ける",
		"load_game": "ロード",
		"save_game": "セーブ",
		"settings": "設定",
		"credits": "クレジット",
		"quit": "終了",
		"settings_title": "設定",
		"graphics": "グラフィック",
		"audio": "オーディオ",
		"gameplay": "ゲームプレイ",
		"language": "言語",
		"master_volume": "マスターボリューム",
		"music_volume": "音楽",
		"sfx_volume": "効果音",
		"voice_volume": "音声",
		"fullscreen": "フルスクリーン",
		"resolution": "解像度",
		"apply": "適用",
		"cancel": "キャンセル",
		"difficulty": "難易度",
		"easy": "簡単",
		"normal": "普通",
		"hard": "難しい",
		"attack": "攻撃",
		"defend": "防御",
		"magic": "魔法",
		"items": "アイテム",
		"flee": "逃走",
		"victory": "勝利！",
		"defeat": "敗北...",
		"character": "キャラクター",
		"inventory": "インベントリ",
		"skills": "スキル",
		"spells": "呪文",
		"equipment": "装備",
		"level": "レベル",
		"health": "体力",
		"mana": "マナ",
		"strength": "力",
		"dexterity": "敏捷",
		"intelligence": "知性",
		"wisdom": "知恵",
		"loading": "読み込み中...",
		"saving": "保存中...",
		"paused": "一時停止",
		"game_over": "ゲームオーバー",
		"confirm": "確認",
		"back": "戻る",
		"yes": "はい",
		"no": "いいえ",
		"ok": "OK"
	}
