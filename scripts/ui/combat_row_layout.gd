class_name CombatRowLayout
extends RefCounted
## Computes separate positions for a row of differently sized, already ordered card views.

static func arrange(widths: Array, desired_centers: Array, left: float, right: float, gap: float) -> Dictionary:
	var count := widths.size()
	if count == 0:
		return { "scale": 1.0, "centers": [] }
	var available := maxf(1.0, right - left)
	var total := 0.0
	for width in widths:
		total += float(width)
	var spacing := minf(gap, available / maxf(1.0, float(count) * 4.0))
	var scale_factor := minf(1.0, maxf(0.01, (available - spacing * (count - 1)) / maxf(total, 1.0)))
	var centers: Array = []
	var edge := left
	var remaining := total * scale_factor + spacing * (count - 1)
	for i in count:
		var width := float(widths[i]) * scale_factor
		var half := width / 2.0
		remaining -= width
		var center := clampf(float(desired_centers[i]), edge + half, right - remaining - half)
		centers.append(center)
		edge = center + half + spacing
		if i < count - 1:
			remaining -= spacing
	return { "scale": scale_factor, "centers": centers }
