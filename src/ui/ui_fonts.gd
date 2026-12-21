class_name UiFonts
extends RefCounted
## The project's fonts (all SIL Open Font License, see assets/fonts/).
## Barlow Condensed for instruments and HUD (the project default),
## Alegreya SC for titles, Alegreya for history text.

static var _cache := {}


static func _font(path: String) -> Font:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


static func title() -> Font:
	return _font("res://assets/fonts/AlegreyaSC-Bold.ttf")


static func body() -> Font:
	return _font("res://assets/fonts/Alegreya-Variable.ttf")


## Font size for reading surfaces (cards, journal, menus), scaled by the
## player's text size setting. Dashboard instruments keep fixed sizes.
static func px(size: int) -> int:
	return roundi(size * Game.settings.ui_scale)


static func hud_bold() -> Font:
	return _font("res://assets/fonts/BarlowCondensed-SemiBold.ttf")


static func hud() -> Font:
	return _font("res://assets/fonts/BarlowCondensed-Medium.ttf")
