extends RefCounted
## Pequenos símbolos de ação da Crônica, desenhados com formas (sem caracteres de fonte, que podem faltar
## em alguns builds). Chamado de dentro do _draw de outro item: `draw_action_icon(canvas, nome, centro, raio, cor)`.
## Nomes: play, spark, bolt, attack, minus, plus, cross, bullet, clock, cycle, forbidden, diamond, card,
## orb, shield, wing; qualquer outro desenha um ponto.

static func draw_action_icon(canvas: CanvasItem, icon_name: String, center: Vector2, radius: float, color: Color) -> void:
	var width := maxf(1.5, radius * 0.22)
	match icon_name:
		"play":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-0.55, -0.85) * radius,
				center + Vector2(0.9, 0.0) * radius,
				center + Vector2(-0.55, 0.85) * radius,
			]), color)
		"spark":
			var star := PackedVector2Array()
			for index in 8:
				var angle := index * TAU / 8.0 - PI / 2.0
				var reach := 1.0 if index % 2 == 0 else 0.32
				star.append(center + Vector2.from_angle(angle) * radius * reach)
			canvas.draw_colored_polygon(star, color)
		"bolt":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(0.25, -1.0) * radius,
				center + Vector2(-0.65, 0.1) * radius,
				center + Vector2(-0.05, 0.1) * radius,
				center + Vector2(-0.3, 1.0) * radius,
				center + Vector2(0.65, -0.2) * radius,
				center + Vector2(0.05, -0.2) * radius,
			]), color)
		"attack":
			canvas.draw_line(center + Vector2(-0.8, -0.8) * radius, center + Vector2(0.8, 0.8) * radius, color, width * 1.2, true)
			canvas.draw_line(center + Vector2(0.8, -0.8) * radius, center + Vector2(-0.8, 0.8) * radius, color, width * 1.2, true)
			canvas.draw_circle(center, radius * 0.22, color)
		"minus":
			canvas.draw_line(center + Vector2(-0.7, 0.0) * radius, center + Vector2(0.7, 0.0) * radius, color, width * 1.3, true)
		"plus":
			canvas.draw_line(center + Vector2(-0.7, 0.0) * radius, center + Vector2(0.7, 0.0) * radius, color, width * 1.3, true)
			canvas.draw_line(center + Vector2(0.0, -0.7) * radius, center + Vector2(0.0, 0.7) * radius, color, width * 1.3, true)
		"cross":
			canvas.draw_line(center + Vector2(-0.6, -0.6) * radius, center + Vector2(0.6, 0.6) * radius, color, width * 1.3, true)
			canvas.draw_line(center + Vector2(-0.6, 0.6) * radius, center + Vector2(0.6, -0.6) * radius, color, width * 1.3, true)
		"bullet":
			canvas.draw_circle(center, radius * 0.4, color)
		"clock":
			canvas.draw_arc(center, radius * 0.85, 0.0, TAU, 24, color, width, true)
			canvas.draw_line(center, center + Vector2(0.0, -0.55) * radius, color, width, true)
			canvas.draw_line(center, center + Vector2(0.4, 0.2) * radius, color, width, true)
		"cycle":
			canvas.draw_arc(center, radius * 0.7, 0.0, TAU * 0.78, 20, color, width, true)
			var tip := center + Vector2.from_angle(TAU * 0.78) * radius * 0.7
			canvas.draw_colored_polygon(PackedVector2Array([
				tip + Vector2(-0.45, -0.1) * radius,
				tip + Vector2(0.45, -0.25) * radius,
				tip + Vector2(0.0, 0.5) * radius,
			]), color)
		"forbidden":
			canvas.draw_arc(center, radius * 0.8, 0.0, TAU, 24, color, width, true)
			canvas.draw_line(center + Vector2(-0.57, 0.57) * radius, center + Vector2(0.57, -0.57) * radius, color, width, true)
		"diamond":
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(0.0, -0.8) * radius,
				center + Vector2(0.65, 0.0) * radius,
				center + Vector2(0.0, 0.8) * radius,
				center + Vector2(-0.65, 0.0) * radius,
				center + Vector2(0.0, -0.8) * radius,
			]), color, width, true)
		"card":
			canvas.draw_rect(Rect2(center + Vector2(-0.55, -0.8) * radius, Vector2(1.1, 1.6) * radius), color, false, width)
			canvas.draw_line(center + Vector2(-0.25, -0.35) * radius, center + Vector2(0.25, -0.35) * radius, color, width * 0.8, true)
		"orb":
			canvas.draw_arc(center, radius * 0.78, 0.0, TAU, 24, color, width, true)
			canvas.draw_circle(center + Vector2(-0.22, -0.22) * radius, radius * 0.2, color)
		"shield":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-0.7, -0.75) * radius,
				center + Vector2(0.7, -0.75) * radius,
				center + Vector2(0.7, 0.1) * radius,
				center + Vector2(0.0, 0.95) * radius,
				center + Vector2(-0.7, 0.1) * radius,
			]), color)
		"wing":
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(-0.85, 0.5) * radius,
				center + Vector2(-0.25, -0.7) * radius,
				center + Vector2(0.15, -0.1) * radius,
				center + Vector2(0.85, -0.75) * radius,
			]), color, width * 1.2, true)
		_:
			canvas.draw_circle(center, radius * 0.22, color)
