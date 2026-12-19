extends RefCounted
## The same format seals are used by Meus Decks and the match deck picker.

const ACCENTS := [Color("#e9c477"), Color("#8dcbe6"), Color("#c9a9f1"), Color("#f2a88e"), Color("#afbef7")]


static func accent_for(format: String) -> Color:
	return ACCENTS[_seal_index(format)]


static func _seal_index(format: String) -> int:
	match format:
		DeckDB.COMMANDER_FORMAT: return 1
		DeckDB.GRAND_COMMANDER_FORMAT: return 2
		DeckDB.XG_COMMANDER_FORMAT: return 3
		"formation": return 4
		_: return 0


static func make(format: String, active: bool, edge := 40.0) -> Control:
	var glyph := Control.new()
	glyph.name = "FormatSeal"
	glyph.size = Vector2(40, 40)
	glyph.scale = Vector2.ONE * (edge / 40.0)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_meta("format", format)
	glyph.draw.connect(_draw_seal.bind(glyph, _seal_index(format), accent_for(format), active))
	return glyph


static func _draw_seal(glyph: Control, index: int, accent: Color, active: bool) -> void:
	var rim := accent if active else accent.darkened(0.22)
	var hex := PackedVector2Array([Vector2(20, 1), Vector2(37, 10), Vector2(37, 30), Vector2(20, 39), Vector2(3, 30), Vector2(3, 10)])
	glyph.draw_colored_polygon(hex, Color(accent, 0.12 if active else 0.07))
	hex.append(hex[0])
	glyph.draw_polyline(hex, Color(rim, 0.68), 1.2, true)
	if index == 0:
		glyph.draw_polyline(PackedVector2Array([Vector2(14, 14), Vector2(14, 10), Vector2(28, 10), Vector2(28, 25), Vector2(24, 25)]), rim, 1.3, true)
		glyph.draw_rect(Rect2(11, 14, 13, 16), rim, false, 1.4)
		glyph.draw_line(Vector2(15, 21), Vector2(20, 21), rim, 1.2, true)
	else:
		var crown := PackedVector2Array([Vector2(10, 16), Vector2(15, 20), Vector2(20, 13), Vector2(25, 20), Vector2(30, 16), Vector2(27, 27), Vector2(13, 27), Vector2(10, 16)])
		glyph.draw_polyline(crown, rim, 1.4, true)
		glyph.draw_line(Vector2(14, 30), Vector2(26, 30), rim, 1.3, true)
		if index >= 2:
			glyph.draw_polyline(PackedVector2Array([Vector2(9, 12), Vector2(20, 7), Vector2(31, 12)]), rim, 1.1, true)
			glyph.draw_circle(Vector2(20, 23), 1.8, rim)
		if index == 3:
			glyph.draw_line(Vector2(15, 23), Vector2(18, 23), rim, 1.0, true)
			glyph.draw_line(Vector2(22, 23), Vector2(25, 23), rim, 1.0, true)
