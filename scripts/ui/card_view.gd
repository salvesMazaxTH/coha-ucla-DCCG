class_name CardView
extends Control
## A card drawn entirely in code: ornate essence frame (gold foil for the
## Legendary), art window, name plate, keyword panel, embossed cost /
## Ataque / Vida gems, drop shadow, hover glow and the hooks used by the
## table animations (shake, flash, dissolve).

signal left_clicked(view: CardView)
signal right_clicked(view: CardView)
signal drag_started(view: CardView)
signal drag_moved(view: CardView)
signal drag_ended(view: CardView)

const CommanderWordingScript = preload("res://scripts/ui/commander_wording.gd")
const DRAG_PX := 14.0

const BASE := Vector2(120, 170)
const TOP_PLATE_HEIGHT := 13.0 ## name plate height at card scale 1; the art window starts right under it
const ART_TOP := 8.0 + TOP_PLATE_HEIGHT ## top of the art window of a non-champion card
const ART_HEIGHT := 92.0 ## height of the art window of a non-champion card
const BOTTOM_PLATE_HEIGHT := 10.4 ## type plate (tribe + element, spell speed) right under the art window
const CHAMFERED_NAME_MARGIN := 4.0 ## extra room at the left of a name plate whose corner is cut (artifacts)
const PLATE_GAP := 1.6 ## room kept between a plate and the art window, so the window's gold border stays whole
const COST_ORB_ROOM := 26.0 ## width at the plate's right end kept free for the cost orb

## Frame palette per domain: gradient top/bottom, metal trim, glow.
const STYLES := {
	"furia": {"top": "#cf4a20", "bot": "#4a120a", "trim": "#e0a862", "glow": "#ff8a3c"},
	"fluxo": {"top": "#2d7cc4", "bot": "#0b2448", "trim": "#c4dcec", "glow": "#5cc8ff"},
	"natureza": {"top": "#4a9a3c", "bot": "#12301a", "trim": "#c9d89a", "glow": "#8cf06a"},
	"montanha": {"top": "#8a6b45", "bot": "#2e2216", "trim": "#d2bc94", "glow": "#d6a868"},
	"tormenta": {"top": "#9446f2", "bot": "#1a0a4d", "trim": "#fff2a0", "frame_trim": "#c9a2f8", "glow": "#c58cff"}, ## UCLA 3 violet rim; lightning highlights are reserved for lettering and ornaments.
	"trevas": {"top": "#34343a", "bot": "#030304", "trim": "#7c7c85", "glow": "#8a8a96"}, ## near-black gradient, dark-grey trim
	"devocao": {"top": "#fffaee", "bot": "#b8a676", "trim": "#e6c25a", "glow": "#fff6c8"}, ## pearl white over champagne, gold trim: the only frame that stays light all the way down (legendary is saturated gold)
	"neutra": {"top": "#7b7a78", "bot": "#1f1f20", "trim": "#b49b72", "glow": "#dcd8d0"}, ## colourless dark grey with a bronze trim
	# Free hue for a future domain: periwinkle lilac, the only violet frame
	# "vento": {"top": "#c4bdf2", "bot": "#37336a", "trim": "#f2f0ff", "glow": "#cfc8ff"},
	"mythic": {"top": "#f8c565", "bot": "#74400c", "trim": "#ffe8b0", "glow": "#ffb23a"}, ## amber gold frame; the ruby rarity gem is independent
	"back": {"top": "#2e2658", "bot": "#100c22", "trim": "#c9a24e", "glow": "#9d86ff"},
}
const MAX_SHOWN_DOMAINS := 4 ## a card with more domains than this only shows the first ones in its frame
const SIGIL_COLOR := Color("#f4efe6") ## domain sigils are one flat off-white shape (like the Magic colour symbols), never tinted or shaded
const TRIGGER_COL :=Color("#ff9a4a") ## trigger tags: same weight as keywords, orange to read as another category
const DURABILITY_COL := Color("#d9c7a0") ## the Durabilidade counter of artifacts: worn brass, a different category from triggers and keywords
const KEYWORD_COL := Color("#ffe9a8") ## keyword names wherever they appear inside rules text
const ACTION_KEYWORD_COL := Color("#8bd8f2") ## verbal mechanics (Moer, Dragar), distinct from state keywords
const GOLD_TRIM := Color("#f3d27a")
const COST_COL := UITheme.MOMENTUM
const ATK_COL := Color("#c8402e")
const HP_COL := Color("#2f9e58")
const FROST := Color("#cfefff")
const FROST_DEEP := Color("#4fc3ff") ## saturated ice blue: what makes a Congelada card readable from across the table
const STUN_COL := Color("#ffc233") ## Atordoamento: dizzy amber-gold, distinct from frost blue and doom violet
const BURN_COL := Color("#ff7043") ## Queimadura: hot orange-red, distinct from damage red and frost blue
const POISON_COL := Color("#b8e86b") ## Veneno: acid-lime drop over a deep violet medallion
const BLEED_COL := Color("#e85d75") ## Sangramento: reserved by the same shared badge for the future keyword
## Fixed medallion order, so a status keeps its slot. Atordoada comes first: it is the one that changes what the unit can do, so it stays pinned and never takes turns.
const HEAL_BLOCK_COL := Color("#ff6f91") ## Sem cura (block_healing): rose-pink cross under a ban slash, distinct from Veneno lime, doom violet and frost blue
const SILENCE_COL := Color("#b4badf")
var silence_badge_hidden := false ## replay reveals the live badge when the seal closes
const STATUS_ORDER := ["silenciada", "atordoada", "queimadura", "veneno", "sangramento", "sem_cura", "congelar", "fragmento"] # TEMP "congelar": pseudo 5th status for the status-badge scenario
const MAX_STATUS_MEDALLIONS := 3 ## medallions that fit in the column; with more statuses the last one takes turns
const STATUS_TURN_SECONDS := 1.6 ## how long the sharing medallion shows each status before the next one
const DOT_BADGE_ENLARGEMENT :=1.75 ## size of the marker medallion (Queimadura/Veneno) vs. the other card badges; big enough to read the count on Leaders, which have no overlay
const DOOM_COL := Color("#b57bff") ## Condenada: sickly violet, always paired with a skull so it is not confused with the magic-shield lilac
const DEATH_WARD_COL := Color("#72e7ff") ## Baluarte armado: bright cyan so it reads as a persistent ready state
## Ice spikes of a frozen card, as [x across the card 0..1, length in base px, half width in base px].
const FROST_ICICLES := [[0.24, 11.0, 2.6], [0.34, 19.0, 3.2], [0.45, 9.0, 2.2], [0.56, 24.0, 3.6], [0.67, 13.0, 2.6], [0.77, 20.0, 3.2], [0.88, 10.0, 2.4]] ## hang from the top edge
const FROST_CRYSTALS := [[0.08, 16.0, 4.0], [0.21, 28.0, 5.0], [0.34, 13.0, 3.6], [0.5, 34.0, 5.6], [0.64, 17.0, 4.0], [0.78, 26.0, 5.0], [0.92, 15.0, 3.8]] ## stand on the bottom edge of the art
const FROST_GLINTS := [Vector2(0.3, 0.2), Vector2(0.74, 0.3), Vector2(0.52, 0.58), Vector2(0.18, 0.5), Vector2(0.84, 0.12), Vector2(0.62, 0.8)] ## twinkling stars

var card_id := ""
var domain_badge_only := "" ## draw only the reusable domain seal, for deck chips and other compact summaries
var inst: Dictionary = {} ## unit on board (live stats) or hand instance
var uid := 0
# These redraw the card themselves when they change: the card has no per-frame redraw anymore.
var face_down := false:
	set(value):
		if face_down != value:
			face_down = value
			queue_redraw()
var highlight := Color.TRANSPARENT: ## outline for selection/targets
	set(value):
		if highlight != value:
			highlight = value
			queue_redraw()
var rapidez_sparks := false: ## the unit has Rapidez and combat is on: sparks circle its frame (set by main.gd, reset in update_card)
	set(value):
		if rapidez_sparks != value:
			rapidez_sparks = value
			queue_redraw()
var spiritual_dodge_active := false:
	set(value):
		if spiritual_dodge_active == value:
			return
		spiritual_dodge_active = value
		if not value and is_instance_valid(_spiritual_dodge):
			_spiritual_dodge.hide()
		queue_redraw()
var pacifist_ribbons := false:
	set(value):
		if pacifist_ribbons == value:
			return
		pacifist_ribbons = value
		if not value and _pacifist_ribbons != null:
			_pacifist_ribbons.hide()
		queue_redraw()
var ability_ready := false: ## an "Ao Ativar" ability or a Transformar can be used right now: violet glow, distinct from the green attack glow
	set(value):
		if ability_ready != value:
			ability_ready = value
			queue_redraw()
const ABILITY_GLOW := Color("#c07bff")
var dim := false:
	set(value):
		if dim != value:
			dim = value
			queue_redraw()
var cost_override := -1
var commander_rules := false
var text_suffix := "" ## live count appended to the rules text in the big view (e.g. "(agora: 3)")
var snowball_level := GameState.SNOWBALL_BASE_LEVEL ## the owner's Bola de Neve level, shown where the card text says "{nivel}"
var text_bonuses := {} ## what other cards add to this card's printed damage/draw right now (GameState.live_text_bonuses); shown as "*N*"

## Fills the live numbers of a rules text: "Cause {nivel} de dano" reads "Cause 5 de dano" once the
## owner's Bola de Neve has grown to 5. Without an owner (collection, deck builder) the level stays
## at its starting value, 1. Static so the big view in Main fills the text the same way.
## `bonuses` ({"damage": N, "draw": N}, see GameState.live_text_bonuses) are the amounts other cards add to the
## printed numbers right now: those numbers are replaced by the new total between asterisks ("*5*"), so the
## player sees which numbers are amplified. {} leaves the text untouched.
static func fill_live_numbers(rules: String, level: int, bonuses: Dictionary = {}) -> String:
	return mark_amplified_numbers(rules.replace("{nivel}", str(level)), bonuses)

## Rewrites the damage and draw numbers of a spell text as "*total*" (printed number + bonus).
## Texts whose damage is a total built from something else ("para cada", "por Momentum", the "Distribui" spread)
## keep their printed damage, because the bonus is not a flat +N on a number written in the text.
static func mark_amplified_numbers(rules: String, bonuses: Dictionary) -> String:
	var marked := rules
	var draw_bonus := int(bonuses.get("draw", 0))
	if draw_bonus > 0:
		marked = _add_bonus_to_matches(marked, "(compra )(\\d+)", draw_bonus)
	var damage_bonus := int(bonuses.get("damage", 0))
	if damage_bonus > 0 and not _damage_is_a_built_total(marked):
		for damage_pattern in ["()(\\d+)(?= de dano)", "(causa )(\\d+)", "(ou )(\\d+)(?= se )", "(e )(\\d+)(?= às criaturas adjacentes)"]:
			marked = _add_bonus_to_matches(marked, damage_pattern, damage_bonus)
	return marked

## True for a text that scales damage by something ("1 de dano para cada ...", "por Momentum") or spreads it.
static func _damage_is_a_built_total(rules: String) -> bool:
	return rules.contains("para cada") or rules.contains("Distribui") or rules.contains(" por ")

## For every match of `pattern` (group 1 = leading words kept as they are, group 2 = the number) replaces the
## number by "*number + bonus*". Numbers that are already marked are not touched twice.
static func _add_bonus_to_matches(rules: String, pattern: String, bonus: int) -> String:
	var regex := RegEx.create_from_string(pattern)
	var result := ""
	var copied_until := 0
	for found in regex.search_all(rules):
		var number_start := found.get_start(2)
		var number_end := found.get_end(2)
		if number_start > 0 and rules[number_start - 1] == "*":
			continue
		result += rules.substr(copied_until, number_start - copied_until)
		result += "*%d*" % (int(found.get_string(2)) + bonus)
		copied_until = number_end
	return result + rules.substr(copied_until)
var hovered := false:
	set(value):
		if hovered != value:
			hovered = value
			queue_redraw()
var hit_pad := 0.0 ## extra hit area below the card (lifted hand cards)
## Hover / drag zoom. Unlike the node's `scale`, which stretches the already drawn card (and blurs
## its text), the card is redrawn at the bigger size, so every glyph stays sharp.
var zoom := 1.0:
	set(value):
		if zoom != value:
			zoom = value
			queue_redraw()
var _face_size := Vector2.ZERO ## the size the card face is drawn at: size * zoom, in whole pixels
var _painting_photo := false ## this CardView is the hidden painter inside CardPhotoStudio
## Short-lived cards (ghosts) use a photo only if one already exists: painting a new one for a card about to
## burn away would cost a phone a whole frame for nothing.
var never_bake := false
var _photo_padding := 0.0 ## clear pixels around a photo slot, measured in card drawing units
var _photo_slot_height := 0.0 ## height of one stacked photo slot, measured in card drawing units
var _photo_in_use: CardPhotoStudio.Photo
var _photo_transform_seen := Transform2D.IDENTITY
var _last_motion_frame := -100
var _waiting_to_settle := false
static var _is_headless := DisplayServer.get_name() == "headless"
## Animation hooks, driven by tweens: draw offsets (hit tremor, attack
## lunge) and a red hit flash 0..1.
var shake := Vector2.ZERO:
	set(v):
		if shake != v:
			shake = v
			queue_redraw()
var lunge := Vector2.ZERO:
	set(v):
		if lunge != v:
			lunge = v
			queue_redraw()
var flash := 0.0:
	set(v):
		if flash != v:
			flash = v
			queue_redraw()
## Trigger going off: proc 0..1 is the pop + rim light, proc_wave 0..1 the ring pulsing out
## and the light sweeping across the card (0 = off).
var proc_color := TRIGGER_COL ## Ao Entrar keeps orange; only a keyword pulse changes the rim tint.
var proc := 0.0:
	set(v):
		if proc != v:
			proc = v
			queue_redraw()
var proc_wave := 0.0:
	set(v):
		if proc_wave != v:
			proc_wave = v
			queue_redraw()
## Congelada: how far the ice has grown over the card (0 = none yet, 1 = fully frozen). It is 1 by
## default; Main sets it to 0 and tweens it up at the moment of the freeze, so the ice spreads over the card.
var frost_grow := 1.0:
	set(v):
		if frost_grow != v:
			frost_grow = v
			queue_redraw()
## The instant of freezing (0 = off, 1 = finished): a white-blue flash and two shockwaves of ice.
var frost_burst := 0.0:
	set(v):
		if frost_burst != v:
			frost_burst = v
			queue_redraw()
## Proibida de jogar: a play restriction (restrict_play) bars this card right now, so it is drawn under a
## padlock and two crossed chains (ChainLockFx). Main sets it on the hand cards; dragging it rattles the lock.
var locked := false:
	set(value):
		if locked != value:
			locked = value
			queue_redraw()
## How far the chains have closed over the card (0 = not yet, 1 = locked). It is 1 by default, so a card
## that was already locked simply shows the lock; play_lock_in() tweens it up from 0 when the lock arrives.
var lock_in := 1.0:
	set(value):
		if lock_in != value:
			lock_in = value
			queue_redraw()
## The lock falling away when the restriction ends (0 = still locked, 1 = gone), see play_unlock().
var lock_release := 0.0:
	set(value):
		if lock_release != value:
			lock_release = value
			queue_redraw()
## A tug on the lock when the player tries to drag the card (1 = just tugged, dying down to 0).
var lock_rattle := 0.0:
	set(value):
		if lock_rattle != value:
			lock_rattle = value
			queue_redraw()
var _lock_tween: Tween
var _rattled_this_press := false ## one rattle per press, however long the finger keeps pulling
var shadow := true
var battlefield_stats_only := false ## experimental face: art, icons and current Attack/Life only
var show_rapidez_badge_in_overlay := false ## the enlarged card view also shows Rapidez
var static_stack_edge := false ## background copy: just the still frame and art
## Voo on the board: the card is lifted off the table and drifts in a slow, endless loop (up, down and
## sideways), while its shadow stays on the table below it. Main sets it every render; gaining or losing Voo rises or lands smoothly.
var floating := false:
	set(value):
		if value == floating:
			return
		floating = value
		if _float_tween != null:
			_float_tween.kill()
		if not is_inside_tree(): # a view built already flying (every re-render) is simply up there
			_float_strength = 1.0 if floating else 0.0
			return
		_float_tween = create_tween()
		_float_tween.tween_property(self, "_float_strength", 1.0 if floating else 0.0, 0.9) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
var _float_strength := 0.0 ## 0 = resting on the table, 1 = fully up in the air
var _float_tween: Tween
const FLOAT_LIFT := 0.065 ## how high a flying card hangs, as a share of its height
const FLOAT_BOB := 0.032 ## how far it rises and sinks, as a share of its height
const FLOAT_SWAY := 0.05 ## how far it drifts to each side, as a share of its width
const FLOAT_GROW := 0.035 ## how much bigger it looks up there (closer to the eye)
var fatigue := 0## > 0: not a real card but the Fadiga pseudo-card, showing this much damage

## Frame silhouette of the card being drawn: artifacts get cut (chamfered) corners instead of round ones,
## so a non-unit permanent reads differently from a unit at a glance. Only the big frame corners are cut.
var _chamfer_frame := false
const FRAME_CORNER_MIN := 5.0 ## corner radius (in base px) from which _chamfer_frame applies; small panels stay rounded
const RARITY_LABELS := {"uncommon": "Incomum", "epic": "Épica", "mythic": "Mítica", "champion": "Campeã"}
const SAFEGUARD_SHADER := preload("res://scripts/ui/shaders/safeguard_veil.gdshader")
var _safeguard_veil: ColorRect
var _champion_gem_layer: ChampionGemLayer
const ARCH_HEIGHT := 0.42 ## artifacts: how far down the art window (fraction of its height) the arch reaches
var _art_window := PackedVector2Array() ## outline of the art window of the card being drawn (see _art_window_pts)
const FULL_ART_BORDER := 3.3 ## Same creature ring width as UCLA 3.
const SPELL_FRAME := preload("res://scripts/ui/spell_card_frame.gd")
const TOKEN_FRAME := preload("res://scripts/ui/token_card_frame.gd")
var _token_face := false
var _spell_face := false
var _face_transform := Transform2D.IDENTITY
var _battlefield_stats: BattlefieldStatsBadge

## Live, non-interactive face layer. It never gets baked into an angled card photo.
class BattlefieldStatsBadge extends Node2D:
	const FONT_PX := 24
	const ATTACK_GLYPH := [Vector2(0,-4.8),Vector2(1.4,-3.0),Vector2(1.15,0.7),Vector2(2.6,0.7),Vector2(2.6,2.0),Vector2(0.75,2.0),Vector2(0.75,3.8),Vector2(-0.75,3.8),Vector2(-0.75,2.0),Vector2(-2.6,2.0),Vector2(-2.6,0.7),Vector2(-1.15,0.7),Vector2(-1.4,-3.0)]
	const LIFE_GLYPH := [Vector2(0,-1.8),Vector2(1.45,-3.1),Vector2(3.0,-3.1),Vector2(3.8,-1.9),Vector2(3.8,-0.3),Vector2(2.8,1.1),Vector2(0,3.8),Vector2(-2.8,1.1),Vector2(-3.8,-0.3),Vector2(-3.8,-1.9),Vector2(-3.0,-3.1),Vector2(-1.45,-3.1)]
	const GLYPH_INK := Color("#b5bac5")
	var attack := ""
	var life := ""
	var attack_ink := Color.WHITE
	var life_ink := Color.WHITE
	var _plate: StyleBoxFlat

	func set_values(atk: int, hp: int, atk_ink: Color, hp_ink: Color) -> void:
		var next_attack := str(atk)
		var next_life := str(hp)
		if next_attack == attack and next_life == life and atk_ink == attack_ink and hp_ink == life_ink:
			return
		attack = next_attack
		life = next_life
		attack_ink = atk_ink
		life_ink = hp_ink
		queue_redraw()

	func _draw() -> void:
		if _plate == null:
			_plate = UITheme.box(Color("#151923"), 10, Color("#b1a382"), 1)
		var font := UITheme.font("heavy")
		var atk_width := font.get_string_size(attack, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x
		var hp_width := font.get_string_size(life, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x
		var w := maxf(68.0, atk_width + hp_width + 34.0)
		var plate_rect := Rect2(-w / 2.0, -16.0, w, 32.0)
		draw_style_box(_plate, plate_rect)
		var baseline := (font.get_ascent(FONT_PX) - font.get_descent(FONT_PX)) * 0.5
		var content_w := atk_width + hp_width + 14.0
		var x := -content_w / 2.0
		draw_string(font, Vector2(x, baseline), attack, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX, attack_ink)
		var divider_x := roundf(x + atk_width + 7.0)
		draw_line(Vector2(divider_x, -8), Vector2(divider_x, 8), Color("#9a9282"), 1.4, true)
		draw_string(font, Vector2(x + atk_width + 14.0, baseline), life, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX, life_ink)
		_draw_glyph(ATTACK_GLYPH, Vector2(-w * 0.5 + 7.0, -8.3))
		_draw_glyph(LIFE_GLYPH, Vector2(w * 0.5 - 7.0, -8.3))

	func _draw_glyph(shape: Array, origin: Vector2) -> void:
		var points := PackedVector2Array()
		for point: Vector2 in shape:
			points.append(origin + point)
		draw_colored_polygon(points, GLYPH_INK)



func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_instance_valid(_battlefield_stats) and _battlefield_stats.visible:
		_place_battlefield_stats()


func _place_battlefield_stats() -> void:
	var angle := get_global_transform_with_canvas().get_rotation()
	var half_depth := lerpf(_face_size.y, _face_size.x, absf(sin(angle))) * 0.5
	var badge_scale := _face_size.x / BASE.x
	var offset := Vector2(0.0, half_depth - 20.0 * badge_scale).rotated(-angle)
	_battlefield_stats.rotation = -angle
	_battlefield_stats.position = _face_transform * (_face_size * 0.5 + offset)
	_battlefield_stats.scale = Vector2.ONE * badge_scale * _face_transform.x.length()


func _sync_battlefield_stats(cd: Dictionary) -> void:
	if not battlefield_stats_only or face_down or fatigue > 0 or cd.get("type", "") != "unit":
		if is_instance_valid(_battlefield_stats):
			_battlefield_stats.hide()
		return
	if not is_instance_valid(_battlefield_stats):
		_battlefield_stats = BattlefieldStatsBadge.new()
		_battlefield_stats.name = &"BattlefieldStatsBadge"
		# Draw after our card face by child order, at the same canvas depth as the card.
		add_child(_battlefield_stats)
		set_notify_transform(true)
	var stats := _unit_face_stats(cd)
	_battlefield_stats.set_values(stats[0], stats[1], stats[2], stats[3])
	_place_battlefield_stats()
	_battlefield_stats.show()


var _t := 0.0
var _redraw_acc := 0.0
var _flight_redraw_acc := 0.0
var _status_overflow := false ## more statuses than medallions: the last slot rotates, so the card keeps redrawing
var _holding := false
var _long := false
var _press_id := 0
var _press_pos := Vector2.ZERO
var input_position := Vector2.ZERO
var _screen_touch_index := -1
var draggable := false ## set by Main: hand cards that can be played are dragged onto the board
var dragging := false
static var _thumbnail_cache := {} ## art file -> small copy of the art
static var _tex_cache := {}
static var _dissolve: Shader
static var _banish: Shader
static var _stealth_shader: Shader
static var _shield_dome_shader: Shader
var _shield_dome: ColorRect = null ## energy dome of the three shields (see _place_shield_dome)
static var _indestructible_shader: Shader
var _indestructible_glow: ColorRect = null ## animated steel rim and sheen of Indestrutível (see _place_indestructible_glow)
const PACIFIST_RIBBON_SHADER = preload("res://scripts/ui/shaders/pacifist_ribbons.gdshader")
var _pacifist_ribbons: Control
var _spiritual_dodge: ColorRect
static var _rapidez_sparks_shader: Shader
var _rapidez_sparks: ColorRect = null ## animated sparks circling a fast unit during combat (see _place_rapidez_sparks)
static var _fragment_aura_shader: Shader
var _fragment_aura: ColorRect = null ## animated violet cracks and shards of a unit bearing Fragmentos (see _place_fragment_aura)
static var _life_strike_material: ShaderMaterial
var _life_strike_glow: ColorRect
static var _card_glow_shader: Shader
var _card_glow: ColorRect = null ## animated rings, legendary shine, stun stars and sleepy "z"s (see _place_card_glow)

## Keywords that change who can challenge or target whom get an icon medallion (MTG Arena style),
## in this order down a column on the left edge of the card; glyph tint per keyword.
const BADGES := {
	"provocacao": Color("#ffc66b"),
	"voo": Color("#bfe6ff"),
	"longo_alcance": Color("#d6efaa"),
	"furtividade": Color("#cdb6ff"),
	"vigilancia": Color("#ffe39a"),
	"obsessao": Color("#ff7f6e"),
	"prudencia": Color("#9fd0ff"),
	"pacifista": Color("#f3f5ed"),
	"rompante": Color("#ff987c"),
	"rapidez": Color("#8eece4"),
	"prontidao": Color("#ffd27a"),
	"intimidacao": Color("#ffa24d"),
	"salvaguarda": Color("#9ff0d0"),
	"repulsao": Color("#8fc8ff"),
	"eterea": Color("#e6d9ff"),
	"vulneravel": Color("#ff9f91"),
	"inerte": Color("#b5c0c8"),
	"regeneracao": Color("#8df0a0"),
	"roubo_de_vida": Color("#ff6f8f"),
	"toque_letal": Color("#d4e866"),
}

func setup(id: String, instance: Dictionary = {}, size_scale := 1.0) -> CardView:
	card_id = id
	inst = instance
	uid = instance.get("uid", 0)
	custom_minimum_size = (BASE * size_scale).round() # whole pixels, so the text on the card stays crisp
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_t = randf() * 10.0
	mouse_entered.connect(func():
		hovered = true
		queue_redraw())
	mouse_exited.connect(func():
		hovered = false
		queue_redraw())
	if inst.has("damage") and _keywords(CardDB.card_for(id, inst)).has("furtividade"):
		_stealth()
	return self

## Configures this view to draw the standalone domain seal for deck chips and compact summaries.
func setup_domain_badge(domain_id: String, badge_size: float) -> CardView:
	domain_badge_only = domain_id
	size = Vector2.ONE * badge_size
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	return self

## A view kept on the table from the last redraw goes back to how a new one starts (animations may have
## faded, raised, shaken or lit it). Only what differs is changed, so a card at rest is not drawn again.
## `keep_zoom`: a hand card still under the cursor stays lifted and grown.
func return_to_rest(keep_zoom := false) -> void:
	if not visible:
		visible = true
	if modulate != Color.WHITE:
		modulate = Color.WHITE
	if self_modulate != Color.WHITE:
		self_modulate = Color.WHITE
	if z_index != 0:
		z_index = 0
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not keep_zoom:
		zoom = 1.0
	shake = Vector2.ZERO
	lunge = Vector2.ZERO
	flash = 0.0
	proc = 0.0
	proc_color = TRIGGER_COL
	proc_wave = 0.0
	frost_grow = 1.0
	frost_burst = 0.0
	dim = false

## Updates an existing card view after Main confirms this unit kept the same board slot.
func update_card(id: String, instance: Dictionary = {}, size_scale := 1.0) -> void:
	CardPhotoStudio.withdraw(self)
	card_id = id
	inst = instance
	uid = instance.get("uid", 0)
	face_down = false
	highlight = Color.TRANSPARENT
	ability_ready = false
	rapidez_sparks = false
	pacifist_ribbons = false
	spiritual_dodge_active = false
	dim = false
	cost_override = -1
	text_suffix = ""
	snowball_level = GameState.SNOWBALL_BASE_LEVEL
	text_bonuses = {}
	hovered = false
	hit_pad = 0.0
	zoom = 1.0
	shake = Vector2.ZERO
	lunge = Vector2.ZERO
	flash = 0.0
	proc = 0.0
	proc_color = TRIGGER_COL
	proc_wave = 0.0
	frost_grow = 1.0
	frost_burst = 0.0
	if _lock_tween != null:
		_lock_tween.kill()
	locked = false
	lock_in = 1.0
	lock_release = 0.0
	lock_rattle = 0.0
	_rattled_this_press = false
	shadow = true
	fatigue = 0
	_chamfer_frame = false
	_token_face = false
	_spell_face = false
	_art_window.clear()
	_face_size = Vector2.ZERO
	_photo_in_use = null
	_photo_transform_seen = Transform2D.IDENTITY
	_redraw_acc = 0.0
	_flight_redraw_acc = 0.0
	_status_overflow = false
	_holding = false
	_long = false
	_press_id = 0
	_press_pos = Vector2.ZERO
	draggable = false
	dragging = false
	_t = randf() * 10.0
	custom_minimum_size = (BASE * size_scale).round()
	size = custom_minimum_size
	rotation = 0.0
	scale = Vector2.ONE
	z_index = 0
	modulate = Color.WHITE
	self_modulate = Color.WHITE
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	material = null
	set_process(true)
	# Tags and target badges belong to the previous state; the shield shader child can safely be reused.
	for child in get_children():
		if child != _battlefield_stats and child != _shield_dome and child != _indestructible_glow and child != _rapidez_sparks and child != _pacifist_ribbons and child != _spiritual_dodge and child != _fragment_aura and child != _life_strike_glow and child != _card_glow and child != _safeguard_veil and child != _champion_gem_layer:
			remove_child(child)
			child.queue_free()
	if is_instance_valid(_card_glow):
		_card_glow.hide()
	if is_instance_valid(_safeguard_veil):
		_safeguard_veil.hide()
	if is_instance_valid(_champion_gem_layer):
		_champion_gem_layer.hide()
	if is_instance_valid(_shield_dome):
		_shield_dome.hide()
	if is_instance_valid(_indestructible_glow):
		_indestructible_glow.hide()
	if is_instance_valid(_rapidez_sparks):
		_rapidez_sparks.hide()
	if is_instance_valid(_fragment_aura):
		_fragment_aura.hide()
	if is_instance_valid(_life_strike_glow):
		_life_strike_glow.hide()
	if inst.has("damage") and _keywords(CardDB.card_for(id, inst)).has("furtividade"):
		_stealth()
	queue_redraw()

## Furtividade on the board: half see-through card under a drifting fog (shader, no redraws).
func _stealth() -> void:
	if _stealth_shader == null:
		_stealth_shader = load("res://scripts/ui/shaders/stealth.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _stealth_shader
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("fog_layers", GraphicsQuality.fog_layers)
	m.set_shader_parameter("fog_swirl", GraphicsQuality.fog_swirl)
	material = m

func _has_point(p: Vector2) -> bool:
	var zoom_shift := pivot_offset * (1.0 - zoom)
	return Rect2(zoom_shift + _float_motion()["offset"], size * zoom + Vector2(0, hit_pad)).has_point(p)

## Phones/tablets: no hover and no right button, so tap = click and long-press = overlay.
static var touched := false ## set by Main on any real touch event; cleared by a real mouse

static func touch_ui() -> bool:
	return touched or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") 		or DisplayServer.is_touchscreen_available()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if not _holding:
				_screen_touch_index = e.index
				_begin_press(_touch_to_canvas_position(e.position))
		elif e.index == _screen_touch_index:
			input_position = _touch_to_canvas_position(e.position)
			_screen_touch_index = -1
			_end_press()
		accept_event()
		return
	if e is InputEventScreenDrag and e.index == _screen_touch_index:
		input_position = _touch_to_canvas_position(e.position)
		_drag_to(input_position)
		accept_event()
		return
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		return
	# a locked card is pressed and pulled like a draggable one, but the pull only rattles its lock
	if e is InputEventMouseMotion and _holding and (draggable or locked):
		input_position = e.global_position
		_drag_to(input_position)
		accept_event()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and (touch_ui() or draggable or locked):
		if e.pressed:
			_begin_press(e.global_position)
		else:
			input_position = e.global_position
			_end_press()
		accept_event()
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			input_position = e.global_position
			left_clicked.emit(self)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			right_clicked.emit(self)
			accept_event()
		# any other button (the wheel) is left alone, so a scroll container behind the card can use it

## Inside _gui_input, Godot hands a touch's position relative to THIS card (its top-left corner is
## (0, 0)), not relative to the screen like in _input. This turns it back into the table's coordinates,
## so it also works while the card is moved, scaled or tilted (hand fan, tapped card).
func _touch_to_canvas_position(local_position: Vector2) -> Vector2:
	return get_global_transform() * local_position

func _begin_press(position: Vector2) -> void:
	input_position = position
	_holding = true
	_long = false
	_rattled_this_press = false
	dragging = false
	_press_pos = position
	var id := Time.get_ticks_msec()
	_press_id = id
	if touch_ui():
		get_tree().create_timer(0.4).timeout.connect(func():
			if is_instance_valid(self) and _holding and _press_id == id and not dragging:
				_long = true
				right_clicked.emit(self))

func _drag_to(position: Vector2) -> void:
	if _holding and locked and not draggable:
		# pulling a chained card: the lock rattles instead, and letting go afterwards is not a click
		if not _rattled_this_press and position.distance_to(_press_pos) > DRAG_PX:
			_rattled_this_press = true
			_long = true
			rattle_lock()
		return
	if not _holding or not draggable:
		return
	if not dragging and position.distance_to(_press_pos) > DRAG_PX:
		dragging = true
		drag_started.emit(self)
	if dragging:
		drag_moved.emit(self)

func _end_press() -> void:
	_holding = false
	if dragging:
		dragging = false
		drag_ended.emit(self)
	elif not _long:
		left_clicked.emit(self)

func finish_pointer_interaction() -> void:
	_holding = false
	dragging = false
	_screen_touch_index = -1

func _process(delta: float) -> void:
	# (the shield dome is not here on purpose: it animates in its own shader, see _place_shield_dome)
	# A cached picture must be snapped again whenever its card moves to a different screen pixel.
	# (a ghost drawn without a photo moves fine as it is: redrawing it would only cost time)
	var draws_live_for_good := never_bake and _photo_in_use == null
	if GraphicsQuality.bake_card_faces and not _is_headless and not _painting_photo and not draws_live_for_good:
		var render_transform := get_viewport().get_final_transform() * get_global_transform_with_canvas()
		if not render_transform.is_equal_approx(_photo_transform_seen):
			_photo_transform_seen = render_transform
			# a card without a photo only needs the first frame of a move, to ask for a flight photo
			if _photo_in_use != null or not _waiting_to_settle:
				queue_redraw()
			_last_motion_frame = Engine.get_process_frames()
			_waiting_to_settle = true
		elif _waiting_to_settle and Engine.get_process_frames() - _last_motion_frame > 2:
			# it stopped: one more redraw swaps the stretched photo for a sharp one
			_waiting_to_settle = false
			# a card drawn live only asks for its photo here: the studio redraws it once the photo is painted
			var drawn_live := _photo_in_use == null and is_visible_in_tree() and _face_size != Vector2.ZERO
			if not drawn_live or _find_ready_photo(1.0) != null or not CardPhotoStudio.is_waiting(self):
				queue_redraw()
	if _float_strength > 0.0:
		_flight_redraw_acc += delta
		if _flight_redraw_acc >= GraphicsQuality.flight_redraw_interval:
			_flight_redraw_acc = 0.0
			queue_redraw()
	# Glows, shine, frost, stun and sleep animate in shaders (see _place_card_glow): only the chains
	# and a rotating status slot still need the card to redraw.
	if locked or _status_overflow:
		_t += delta
		_redraw_acc += delta
		if _redraw_acc >= GraphicsQuality.card_animation_interval:
			_redraw_acc = 0.0
			queue_redraw()

## The glowing rings around the frame, the legendary shine, the stun stars and the sleepy "z"s, animated by
## card_glow.gdshader on one ColorRect a bit bigger than the face, so the card never redraws for them.
## Each ring set: [color (alpha = strength), ring count, first ring distance, distance between rings,
## line width, first ring alpha, alpha lost per ring, pulse wave]; sizes in base pixels.
func _place_card_glow(face_origin: Vector2, pop: float, s: float, look: Dictionary) -> void:
	var glow: Color = look["glow"]
	var legendary: bool = not face_down and look["cd"].get("rarity", "") in ["champion", "mythic"]
	var stun_stars: bool = not face_down and inst.has("stunned")
	var drowsy: bool = not face_down and inst.get("summoning_sick", false)
	var highlight_wave := Vector4(0.825, 0.175, 4.0, 0.0)
	var rings: Array = []
	if legendary:
		rings.append([Color(glow, 1.0), 4, 2.0, 2.5, 2.5, 0.22, 0.05, Vector4(0.8, 0.2, 4.0, 0.0)])
	if highlight.a > 0:
		rings.append([Color(highlight, 1.0), 4, 2.0, 2.2, 2.2, 0.9, 0.22, highlight_wave])
	elif hovered:
		rings.append([Color(glow, 1.0), 3, 1.5, 2.0, 2.0, 0.5, 0.15, Vector4(1.0, 0.0, 0.0, 0.0)])
	# Ao Ativar rings move outward when the play/attack glow already uses the inner ones
	var outer_start := 2.0 + (4.0 * 2.2 if highlight.a > 0 else 0.0)
	if ability_ready:
		rings.append([Color(ABILITY_GLOW, 1.0), 4, outer_start, 2.2, 2.2, 0.9, 0.22, highlight_wave])
	if look["death_ward"]:
		rings.append([Color(DEATH_WARD_COL, 1.0), 3, 2.5, 2.6, 2.4, 0.9, 0.22, Vector4(0.85, 0.15, 4.0, 0.0)])
	if inst.has("frozen") and frost_grow > 0.0:
		rings.append([Color(FROST_DEEP, frost_grow), 5, 1.5, 2.6, 2.8, 0.95, 0.17, Vector4(0.75, 0.25, 2.5, 0.0)])
	if inst.has("stunned"):
		rings.append([Color(STUN_COL, 1.0), 4, 1.5, 2.4, 2.6, 0.95, 0.2, Vector4(0.7, 0.3, 5.0, 1.7)])
	if inst.has("condemned_turn"):
		rings.append([Color(DOOM_COL, 1.0), 4, 1.5, 2.4, 2.6, 0.9, 0.2, Vector4(0.6, 0.4, 3.2, 0.0)])
	if rings.is_empty() and not stun_stars and not drowsy:
		if _card_glow != null and _card_glow.visible:
			_card_glow.visible = false
		return
	if _card_glow == null:
		if _card_glow_shader == null:
			_card_glow_shader = load("res://scripts/ui/shaders/card_glow.gdshader")
		_card_glow = ColorRect.new()
		_card_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var new_material := ShaderMaterial.new()
		new_material.shader = _card_glow_shader
		new_material.set_shader_parameter("phase", randf() * 10.0)
		_card_glow.material = new_material
		add_child(_card_glow)
		move_child(_card_glow, 0) # under the other shader layers and the badges
	var reach := 0.0 # base pixels from the face to the outer edge of the farthest ring
	for ring in rings:
		reach = maxf(reach, float(ring[2]) + (float(ring[1]) - 1.0) * float(ring[3]) + float(ring[4]) / 2.0)
	var margin := reach * s * pop + 1.0
	var glow_rect := Rect2(face_origin - Vector2(margin, margin), _face_size * pop + Vector2(margin, margin) * 2.0)
	if _card_glow.position != glow_rect.position:
		_card_glow.position = glow_rect.position
	if _card_glow.size != glow_rect.size:
		_card_glow.size = glow_rect.size
	var rad := minf(look["rad"], minf(_face_size.x, _face_size.y) / 2.0)
	var chamfer := 0.0
	if _chamfer_frame and rad >= FRAME_CORNER_MIN * s:
		chamfer = minf(2.0 * rad, minf(_face_size.x, _face_size.y) / 2.0) * pop
	var art: Rect2 = look["art"]
	var glow_material := _card_glow.material as ShaderMaterial
	glow_material.set_shader_parameter("rect_size", glow_rect.size)
	glow_material.set_shader_parameter("margin", margin)
	glow_material.set_shader_parameter("corner_radius", rad * pop)
	glow_material.set_shader_parameter("chamfer_cut", chamfer)
	glow_material.set_shader_parameter("token_face", _token_face)
	var spell_scale := _face_size / BASE * pop
	glow_material.set_shader_parameter("spell_cuts", Vector4(14.0 * spell_scale.x, 14.0 * spell_scale.y, 13.0 * spell_scale.x, 18.0 * spell_scale.y) if _spell_face else Vector4.ZERO)
	glow_material.set_shader_parameter("base_pixel", s * pop)
	glow_material.set_shader_parameter("dim", 1.0 if dim else 0.0)
	glow_material.set_shader_parameter("shine", legendary)
	glow_material.set_shader_parameter("stun_stars", stun_stars)
	glow_material.set_shader_parameter("drowsy", drowsy)
	glow_material.set_shader_parameter("art_rect", Vector4(art.position.x, art.position.y, art.size.x, art.size.y) * pop)
	for slot in 8:
		var prefix := "ring%d_" % slot
		if slot < rings.size():
			var ring: Array = rings[slot]
			glow_material.set_shader_parameter(prefix + "color", ring[0])
			glow_material.set_shader_parameter(prefix + "shape", Vector4(float(ring[1]), float(ring[2]), float(ring[3]), float(ring[4])))
			glow_material.set_shader_parameter(prefix + "fade", Vector2(float(ring[5]), float(ring[6])))
			glow_material.set_shader_parameter(prefix + "wave", ring[7])
		else:
			glow_material.set_shader_parameter(prefix + "color", Color(0, 0, 0, 0))
	if not _card_glow.visible:
		_card_glow.visible = true

## Copies the face data into an off-screen CardView that paints the two still photo slots.
func prepare_photo_painter(signature: Dictionary, padding: float, slot_height: float) -> void:
	card_id = signature["card_id"]
	inst = signature["inst"]
	face_down = signature["face_down"]
	_face_size = signature["face_size"]
	size = _face_size
	cost_override = signature["cost_override"]
	snowball_level = signature["snowball_level"]
	text_bonuses = signature["text_bonuses"]
	commander_rules = bool(signature.get("commander_rules", false))
	battlefield_stats_only = bool(signature.get("battlefield_stats_only", false))
	_painting_photo = true
	_photo_padding = padding
	_photo_slot_height = slot_height
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

## Salvaguarda follows the actual face (including flight, zoom and shake) without rebaking it.
func _place_safeguard_veil(face_origin: Vector2, pop: float, active: bool) -> void:
	if not active:
		if is_instance_valid(_safeguard_veil):
			_safeguard_veil.hide()
		return
	if not is_instance_valid(_safeguard_veil):
		_safeguard_veil = ColorRect.new()
		_safeguard_veil.name = "SafeguardVeil"
		_safeguard_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var veil_material := ShaderMaterial.new()
		veil_material.shader = SAFEGUARD_SHADER
		veil_material.set_shader_parameter("phase", randf() * 10.0)
		_safeguard_veil.material = veil_material
		add_child(_safeguard_veil)
	var face_size := _face_size * pop
	var px := face_size.x / 120.0
	var margin := 14.0 * px
	var veil_size := face_size + Vector2.ONE * margin * 2.0
	_safeguard_veil.position = face_origin - Vector2.ONE * margin
	if _safeguard_veil.size != veil_size:
		_safeguard_veil.size = veil_size
		var veil_material := _safeguard_veil.material as ShaderMaterial
		veil_material.set_shader_parameter("rect_size", veil_size)
		veil_material.set_shader_parameter("margin", margin)
		veil_material.set_shader_parameter("corner_radius", 10.0 * px)
	_safeguard_veil.show()

class ChampionGemLayer extends Control:
	var clock := 0.4
	var radius := 5.5
	var trim := Color.WHITE
	var scroll: ScrollContainer

	func _ready() -> void:
		var ancestor := get_parent()
		while ancestor != null:
			if ancestor is ScrollContainer:
				scroll = ancestor
				break
			ancestor = ancestor.get_parent()
		visibility_changed.connect(_sync_processing)
		_sync_processing()

	func _sync_processing() -> void:
		set_process(is_visible_in_tree())

	func _process(delta: float) -> void:
		if is_instance_valid(scroll) and not scroll.get_global_rect().intersects(get_global_rect()):
			return
		clock += delta
		queue_redraw()

	func _draw() -> void:
		CardView.draw_rarity_gem(self, Vector2(size.x / 2.0, size.y - radius * 3.0 / 5.5), radius, "champion", trim, clock)

func _place_champion_gem(face_origin: Vector2, pop: float, s: float, trim: Color, active: bool) -> void:
	if not active:
		if is_instance_valid(_champion_gem_layer):
			_champion_gem_layer.hide()
		return
	if not is_instance_valid(_champion_gem_layer):
		_champion_gem_layer = ChampionGemLayer.new()
		_champion_gem_layer.name = "ChampionGem"
		_champion_gem_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_champion_gem_layer)
	_champion_gem_layer.position = face_origin
	_champion_gem_layer.size = _face_size * pop
	_champion_gem_layer.radius = 5.5 * s * pop
	_champion_gem_layer.trim = trim
	_champion_gem_layer.show()
	_champion_gem_layer.queue_redraw()

## Escudo / Escudo Mágico / Escudo Supremo: a separate, GPU-animated dome.
func _place_shield_dome(face_origin: Vector2, pop: float, s: float, plain_shield: bool, magic_shield: bool, supreme_shield: bool) -> void:
	if not plain_shield and not magic_shield and not supreme_shield:
		if _shield_dome != null and _shield_dome.visible:
			_shield_dome.visible = false
		return
	if _shield_dome == null:
		if _shield_dome_shader == null:
			_shield_dome_shader = load("res://scripts/ui/shaders/shield_dome.gdshader")
		_shield_dome = ColorRect.new()
		_shield_dome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dome_material := ShaderMaterial.new()
		dome_material.shader = _shield_dome_shader
		dome_material.set_shader_parameter("phase", randf() * 10.0)
		_shield_dome.material = dome_material
		add_child(_shield_dome)
	# room for the dome to spill past the sides and the top of the face; it ends at about 3/4 of its height
	var face_size := _face_size * pop
	var side_room := face_size.x * 0.26
	var top_room := face_size.x * 0.19
	var dome_rect := Rect2(face_origin - Vector2(side_room, top_room), Vector2(face_size.x + side_room * 2.0, top_room + face_size.y * 0.76))
	if _shield_dome.position != dome_rect.position:
		_shield_dome.position = dome_rect.position
	if _shield_dome.size != dome_rect.size:
		_shield_dome.size = dome_rect.size
	var dome_material := _shield_dome.material as ShaderMaterial
	dome_material.set_shader_parameter("rect_size", dome_rect.size)
	dome_material.set_shader_parameter("face_rect", Vector4(side_room, top_room, face_size.x, face_size.y))
	dome_material.set_shader_parameter("base_pixel", s / maxf(_face_size.x, 1.0))
	dome_material.set_shader_parameter("plain_on", 1.0 if plain_shield else 0.0)
	dome_material.set_shader_parameter("spell_on", 1.0 if magic_shield else 0.0)
	dome_material.set_shader_parameter("supreme_on", 1.0 if supreme_shield else 0.0)
	dome_material.set_shader_parameter("detail", 1.0 if GraphicsQuality.effect_detail >= 0.7 else 0.0)
	if not _shield_dome.visible:
		_shield_dome.visible = true

## Indestrutível on the board: a steel rim around the whole card face with running glints and a
## sheen that sweeps over it, painted by indestructible.gdshader on a ColorRect a little bigger than
## the face. Called from _draw with where the face is drawn, so it follows zoom, shake and pop.
## Created the first time a card is indestructible; hidden (not freed) when it stops being.
func _place_indestructible_glow(face_origin: Vector2, pop: float, s: float, indestructible: bool) -> void:
	if not indestructible:
		if _indestructible_glow != null and _indestructible_glow.visible:
			_indestructible_glow.visible = false
		return
	if _indestructible_glow == null:
		if _indestructible_shader == null:
			_indestructible_shader = load("res://scripts/ui/shaders/indestructible.gdshader")
		_indestructible_glow = ColorRect.new()
		_indestructible_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var glow_material := ShaderMaterial.new()
		glow_material.shader = _indestructible_shader
		glow_material.set_shader_parameter("phase", randf() * 10.0)
		_indestructible_glow.material = glow_material
		add_child(_indestructible_glow)
	var margin := 8.0 * s * pop # room around the face for the halo
	var glow_rect := Rect2(face_origin - Vector2(margin, margin), _face_size * pop + Vector2(margin, margin) * 2.0)
	if _indestructible_glow.position != glow_rect.position:
		_indestructible_glow.position = glow_rect.position
	if _indestructible_glow.size != glow_rect.size:
		_indestructible_glow.size = glow_rect.size
	var glow_material := _indestructible_glow.material as ShaderMaterial
	glow_material.set_shader_parameter("rect_size", glow_rect.size)
	glow_material.set_shader_parameter("margin", margin)
	glow_material.set_shader_parameter("corner_radius", 10.0 * s * pop)
	glow_material.set_shader_parameter("base_pixel", s * pop)
	if not _indestructible_glow.visible:
		_indestructible_glow.visible = true

## Rapidez during combat: sparks circling the card's frame, painted by rapidez_sparks.gdshader on a
## ColorRect a little bigger than the face. Called from _draw with where the face is drawn, so it
## follows zoom, shake and pop. Created the first time it is needed; hidden (not freed) otherwise.
func _place_rapidez_sparks(face_origin: Vector2, pop: float, s: float, active: bool) -> void:
	if not active:
		if _rapidez_sparks != null and _rapidez_sparks.visible:
			_rapidez_sparks.visible = false
		return
	if _rapidez_sparks == null:
		if _rapidez_sparks_shader == null:
			_rapidez_sparks_shader = load("res://scripts/ui/shaders/rapidez_sparks.gdshader")
		_rapidez_sparks = ColorRect.new()
		_rapidez_sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sparks_material := ShaderMaterial.new()
		sparks_material.shader = _rapidez_sparks_shader
		sparks_material.set_shader_parameter("phase", randf() * 10.0)
		_rapidez_sparks.material = sparks_material
		add_child(_rapidez_sparks)
	var margin := 9.0 * s * pop # room around the face for the sparks that fly outside it
	var sparks_rect := Rect2(face_origin - Vector2(margin, margin), _face_size * pop + Vector2(margin, margin) * 2.0)
	if _rapidez_sparks.position != sparks_rect.position:
		_rapidez_sparks.position = sparks_rect.position
	if _rapidez_sparks.size != sparks_rect.size:
		_rapidez_sparks.size = sparks_rect.size
	var sparks_material := _rapidez_sparks.material as ShaderMaterial
	sparks_material.set_shader_parameter("rect_size", sparks_rect.size)
	sparks_material.set_shader_parameter("margin", margin)
	sparks_material.set_shader_parameter("corner_radius", 10.0 * s * pop)
	sparks_material.set_shader_parameter("base_pixel", s * pop)
	if not _rapidez_sparks.visible:
		_rapidez_sparks.visible = true

## Two slender edge strips keep the art and stats clear. The GPU animates the butterflies;
## CardView only lays it out when the pose of the card is redrawn.
func _place_pacifist_ribbons(face_origin: Vector2, pop: float, s: float) -> void:
	if not pacifist_ribbons or face_down or fatigue > 0:
		if _pacifist_ribbons != null:
			_pacifist_ribbons.hide()
		return
	if _pacifist_ribbons == null:
		_pacifist_ribbons = Control.new()
		_pacifist_ribbons.name = &"PacifistButterflies"
		_pacifist_ribbons.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var butterflies := ShaderMaterial.new()
		butterflies.shader = PACIFIST_RIBBON_SHADER
		butterflies.set_shader_parameter("phase", float(posmod(uid, 17)) * 0.37)
		for i in 2:
			var strip := ColorRect.new()
			strip.size = Vector2(30.0, 128.0)
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strip.material = butterflies
			if i == 1:
				strip.position.x = BASE.x + 26.0
				strip.scale.x = -1.0
			_pacifist_ribbons.add_child(strip)
		add_child(_pacifist_ribbons)
	var face_scale := s * pop
	var origin := face_origin + Vector2(-13.0 * face_scale, (_face_size.y * pop - 128.0 * face_scale) * 0.49)
	if _pacifist_ribbons.position != origin:
		_pacifist_ribbons.position = origin
	if _pacifist_ribbons.scale.x != face_scale:
		_pacifist_ribbons.scale = Vector2.ONE * face_scale
	_pacifist_ribbons.show()


## A unit bearing Fragmentos looks like it is coming apart: violet cracks, a breathing rim and drifting
## shards, painted by fragment_aura.gdshader on a ColorRect a little bigger than the face. More
## fragments make it stronger. Called from _draw like the other overlays; hidden (not freed) at 0.
func _place_fragment_aura(face_origin: Vector2, pop: float, s: float, fragment_count: int) -> void:
	if fragment_count <= 0:
		if _fragment_aura != null and _fragment_aura.visible:
			_fragment_aura.visible = false
		return
	if _fragment_aura == null:
		if _fragment_aura_shader == null:
			_fragment_aura_shader = load("res://scripts/ui/shaders/fragment_aura.gdshader")
		_fragment_aura = ColorRect.new()
		_fragment_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var aura_material := ShaderMaterial.new()
		aura_material.shader = _fragment_aura_shader
		aura_material.set_shader_parameter("phase", randf() * 10.0)
		_fragment_aura.material = aura_material
		add_child(_fragment_aura)
	var margin := 6.0 * s * pop # room around the face for the halo
	var aura_rect := Rect2(face_origin - Vector2(margin, margin), _face_size * pop + Vector2(margin, margin) * 2.0)
	if _fragment_aura.position != aura_rect.position:
		_fragment_aura.position = aura_rect.position
	if _fragment_aura.size != aura_rect.size:
		_fragment_aura.size = aura_rect.size
	var aura_material := _fragment_aura.material as ShaderMaterial
	aura_material.set_shader_parameter("rect_size", aura_rect.size)
	aura_material.set_shader_parameter("margin", margin)
	aura_material.set_shader_parameter("corner_radius", 10.0 * s * pop)
	aura_material.set_shader_parameter("base_pixel", s * pop)
	aura_material.set_shader_parameter("intensity", clampf(fragment_count / 3.0, 0.0, 1.0))
	if not _fragment_aura.visible:
		_fragment_aura.visible = true

## True when this unit on the board has Indestrutível right now (its own, lent until end of turn,
## or given by an ally's aura / the Momentum surge).
func _is_indestructible_now() -> bool:
	if not inst.has("damage"):
		return false
	for keyword_list_name in ["keywords", "aura_keywords", "surge_keywords"]:
		if inst.get(keyword_list_name, []).has("indestrutivel"):
			return true
	return false

## Rules text as BBCode: trigger names in bold orange, and every keyword name in the text (Voo,
## Escudo Mágico, "Armadura 1"...) in bold yellow, so a card that grants or mentions a keyword
## shows it exactly like the keyword tags do. Use this for any rules text shown in a RichTextLabel.
static func colorize_rules(body: String, line_px := 28) -> String:
	body = _colorize_triggers(body, line_px)
	var ranges := keyword_ranges(body)
	for i in range(ranges.size() - 1, -1, -1):
		var span: Array = ranges[i]
		var word := body.substr(span[0], span[1] - span[0])
		body = body.substr(0, span[0]) + "[b][color=#%s]%s[/color][/b]" % [keyword_color_for_name(word).to_html(false), word] + body.substr(span[1])
	return body

## A separate hue marks action keywords in rules text and glossary headings.
static func keyword_color(keyword_id: String) -> Color:
	return ACTION_KEYWORD_COL if CardDB.keyword(keyword_id).get("category", "state") == "action" else KEYWORD_COL

static func keyword_color_for_name(keyword_name: String) -> Color:
	for keyword_id in CardDB.data()["keywords"]:
		var keyword: Dictionary = CardDB.keyword(String(keyword_id))
		if String(keyword["name"]).to_lower() == keyword_name.to_lower():
			return keyword_color(String(keyword_id))
		for alias in keyword.get("aliases", []):
			if String(alias).to_lower() == keyword_name.to_lower():
				return keyword_color(String(keyword_id))
	return KEYWORD_COL

static var _keyword_regex: RegEx
static var _keyword_names_with_value := {}

## [start, end) character ranges of keyword names in `text`. Longest names win ("Escudo Mágico"
## before "Escudo"), and a keyword with a value ("has_value" in cards.json, e.g. Armadura) swallows
## the number that follows it ("Armadura 1", "Armadura X").
static func keyword_ranges(text: String) -> Array:
	if _keyword_regex == null:
		var names: Array = []
		for kw in CardDB.data()["keywords"].values():
			names.append(String(kw["name"]))
			for alias in kw.get("aliases", []):
				names.append(String(alias))
			if kw.get("has_value", false):
				_keyword_names_with_value[String(kw["name"])] = true
				for alias in kw.get("aliases", []):
					_keyword_names_with_value[String(alias)] = true
		names.sort_custom(func(a, b): return a.length() > b.length())
		_keyword_regex = RegEx.create_from_string(r"(?i)(?<!\p{L})(" + "|".join(names) + r")((?: \d+| X(?!\p{L}))?)(?!\p{L})")
	var out := []
	for m in _keyword_regex.search_all(text):
		var end := m.get_end(1)
		if _keyword_names_with_value.has(m.get_string(1)):
			end = m.get_end(2)
		out.append([m.get_start(1), end])
	return out

func cost_number_color(cost: int, printed: int) -> Color:
	if inst.has("sanctuary_provision_state") or cost < printed:
		return Color("#a8ffa0")
	if cost > printed:
		return Color("#ff8a80")
	return Color.WHITE


func face_rules_text(cd: Dictionary) -> String:
	var raw := String(cd.get("face_text", cd.get("text", "")))
	return fill_live_numbers(CommanderWordingScript.render_card(raw, card_id, commander_rules), snowball_level, text_bonuses) + granted_constant_text(inst)


static func granted_constant_text(instance: Dictionary) -> String:
	var by_artifact := {}
	for grant: Dictionary in instance.get("permanent_buffs", {}).get("artifact_attack_grants", []):
		var id := String(grant["card"])
		by_artifact[id] = int(by_artifact.get(id, 0)) + int(grant["atk"])
	var text := ""
	for id in by_artifact:
		text += "\nConstante: esta criatura tem +%d de Ataque para cada %s que você controla." % [by_artifact[id], CardDB.card(id)["name"]]
	return text


## Like UCLA 2: each trigger in a shared header is orange and bold, but the joiners stay plain.
## Parenthetical notes and speed emblems keep the same formatting as single-trigger headers.
static var _trigger_label_regex: RegEx
static var _trigger_joiner_regex: RegEx

static func _colorize_triggers(body: String, line_px: int) -> String:
	if _trigger_label_regex == null:
		var names: Array[String] = [CommanderWordingScript.HIT_TRIGGER]
		for trigger: Dictionary in CardDB.data()["triggers"].values():
			var name := String(trigger["name"])
			if not name.is_empty() and not names.has(name):
				names.append(name)
		names.sort_custom(func(a, b): return a.length() > b.length())
		for i in names.size():
			var escaped := ""
			for character in names[i]:
				if character in r"\.^$|?*+()[]{}":
					escaped += "\\"
				escaped += character
			names[i] = escaped
		var any_name := "(?:" + "|".join(names) + ")"
		var one_trigger := any_name + r"(?:[ \t]+\([^\r\n)]*\))*"
		var joiner := r"(?:,[ \t]*(?:e[ \t]+)?|[ \t]+e[ \t]+)"
		_trigger_label_regex = RegEx.create_from_string(r"(?i)(?<!\p{L})(" + one_trigger + "(?:" + joiner + one_trigger + r")*)(?:[ \t]+\{(lento|rapido|instantaneo)\})?((?:[ \t]+\([^\r\n)]*\))*):")
		_trigger_joiner_regex = RegEx.create_from_string("(?i)(" + joiner + ")(?=" + any_name + ")")
	var open := "[b][color=#%s]" % TRIGGER_COL.to_html(false)
	var close := "[/color][/b]"
	var matches := _trigger_label_regex.search_all(body)
	# Replace by the captured positions so two identical headers do not double-wrap one another.
	for index in range(matches.size() - 1, -1, -1):
		var m := matches[index]
		var label := _trigger_joiner_regex.sub(m.get_string(1), close + "$1" + open, true)
		var speed := m.get_string(2).to_lower()
		var out := open + label
		if not speed.is_empty():
			out += close + " [img height=%d]res://assets/ui/speed_%s.png[/img]" % [int(line_px * 0.95), speed] + open
		out += m.get_string(3) + ":" + close
		body = body.substr(0, m.get_start()) + out + body.substr(m.get_end())
	return body

## A small copy of the art (made by tools/make_art_thumbnails.py), or the full art if there is none.
## Cards on the table and menu tiles use it: it opens several times faster than the full art on a phone.
static func thumbnail(file: String) -> Texture2D:
	var path := "res://assets/portrait_thumbs/" + file
	if file == "" or not ResourceLoader.exists(path):
		return texture(file)
	return _cached_art(_thumbnail_cache, path, file, GraphicsQuality.thumbnail_cache_limit, "miniatura")

static func texture(file: String) -> Texture2D:
	if file == "":
		return null
	return _cached_art(_tex_cache, "res://assets/portraits/" + file, file, GraphicsQuality.art_cache_limit, "arte")

static func has_full_art(file: String) -> bool:
	return _tex_cache.has(file)

## Width of the small copies; a card art shown wider than this on screen uses the full art instead.
const THUMBNAIL_WIDTH := 384.0

## The art to draw in a window `window_width` wide (in this card's own units), zoomed `crop_zoom` times.
func _art_for_window(file: String, window_width: float, crop_zoom: float) -> Texture2D:
	return art_for_canvas(self, file, window_width * crop_zoom)

## The small copy, unless the art shows wider on screen than the small copy has pixels.
## `width` is in the canvas item's own units (the screen scale is worked out here).
static func art_for_canvas(canvas: CanvasItem, file: String, width: float) -> Texture2D:
	var screen_scale := (canvas.get_viewport().get_final_transform() * canvas.get_global_transform_with_canvas()).x.length()
	var display_width := width * screen_scale
	if display_width > THUMBNAIL_WIDTH * 1.1:
		return texture(file)
	var preview := thumbnail(file)
	# Older/imported thumbnails are not always 384 px wide. Do not stretch one
	# past its real resolution when the full portrait is available.
	if preview != null and display_width > preview.get_width() * 1.1:
		return texture(file)
	return preview

## Loads an art once and keeps it in `cache`. With a `limit`, the art unused the longest is let go past it.
static func _cached_art(cache: Dictionary, path: String, file: String, limit: int, label: String) -> Texture2D:
	if cache.has(file):
		var cached_art: Texture2D = cache[file]
		if limit > 0:
			# A dictionary remembers the order things were added in, so taking the art out and putting it
			# back moves it to the end of the line: the front of the line is always the art unused the longest.
			cache.erase(file)
			cache[file] = cached_art
		return cached_art
	var load_start_ms := Time.get_ticks_msec()
	var loaded_art: Texture2D = load(path) if ResourceLoader.exists(path) else null
	HitchLog.note("%s %s %d ms" % [label, file.get_file(), Time.get_ticks_msec() - load_start_ms])
	cache[file] = loaded_art
	if limit > 0:
		while cache.size() > limit:
			cache.erase(cache.keys()[0])
	return loaded_art

static func texture_cache_stats() -> Dictionary:
	var loaded_count := 0
	var estimated_bytes := 0
	for value in _tex_cache.values() + _thumbnail_cache.values():
		if value is Texture2D:
			var art: Texture2D = value
			var art_size := art.get_size()
			loaded_count += 1
			estimated_bytes += int(float(art_size.x * art_size.y) * 4.0 * 4.0 / 3.0)
	return {
		"entries": _tex_cache.size() + _thumbnail_cache.size(),
		"loaded": loaded_count,
		"estimated_bytes": estimated_bytes,
		"preload_queue": _art_preload_queue.size(),
	}

## The art exactly as the source file on disk, at its full resolution. The imported texture above is
## capped at 1024 px (see the .import files) and compressed, so the full-screen art viewer reads the
## original file instead. If the original is not shipped (a build that only packs imported resources),
## it falls back to the imported texture. Returns null when the card has no art.
static func raw_art_texture(file: String) -> Texture2D:
	if file == "":
		return null
	var path := "res://assets/portraits/" + file
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			image.generate_mipmaps() # smooth when the art is shown smaller than its pixels
			return ImageTexture.create_from_image(image)
	return texture(file)

## Loading one art takes tens of milliseconds (much more on a phone). If a whole hand of new arts loads
## at the moment the cards first show, the game stutters. So when a match starts, the arts of both
## decks are queued here and loaded in the background, one at a time, within a small time budget per frame.
static var _art_preload_queue: Array[String] = []
const ART_PRELOAD_BUDGET_MS := 6 ## time per frame spent loading queued arts (at least one art loads per frame)
## Arts wait for a still table (a load on a phone stalls the frame), but never longer than this.
const ART_PRELOAD_MAX_WAIT_FRAMES := 90
static var _art_preload_frames_waited := 0
static var _full_art_preload_queue: Array[String] = []

## Queues art files (as written in the card data, e.g. "furia/ivan.webp") so their small copies load ahead of time.
## With `full_size`, the full arts load instead (after every small copy already queued).
static func queue_art_preload(files: Array, full_size := false) -> void:
	var queue := _full_art_preload_queue if full_size else _art_preload_queue
	var cache := _tex_cache if full_size else _thumbnail_cache
	for file in files:
		var art_file := String(file)
		if art_file != "" and not cache.has(art_file) and not queue.has(art_file):
			queue.append(art_file)

## Called every frame: loads queued arts until the frame budget is spent.
static func load_queued_arts() -> void:
	if _art_preload_queue.is_empty() and _full_art_preload_queue.is_empty():
		return
	if CardPhotoStudio.something_is_animating() and _art_preload_frames_waited < ART_PRELOAD_MAX_WAIT_FRAMES:
		_art_preload_frames_waited += 1
		return
	_art_preload_frames_waited = 0
	if _art_preload_queue.is_empty():
		# a full art costs several small ones, so it gets a frame of its own
		texture(_full_art_preload_queue.pop_front())
		return
	var start_ms := Time.get_ticks_msec()
	while not _art_preload_queue.is_empty():
		thumbnail(_art_preload_queue.pop_front())
		if Time.get_ticks_msec() - start_ms >= ART_PRELOAD_BUDGET_MS:
			return

## The part of an art texture that shows in a window of `window_size` (the art always fills the window).
## `crop` is the card's optional "art_crop": {"x", "y", "zoom"} (any key may be left out).
##   zoom: 1 = the art just fills the window, 2 = twice as close.
##   x / y: where the window sits in the room the art has left over, 0 = left / top edge, 1 = right / bottom edge.
## Without a crop the art is centered horizontally and sits at the top, unless `default_x` / `default_y` say otherwise.
static func art_source_rect(texture_size: Vector2, window_size: Vector2, crop: Dictionary, default_x := 0.5, default_y := 0.0) -> Rect2:
	var fill_scale := maxf(window_size.x / texture_size.x, window_size.y / texture_size.y)
	var zoom := maxf(float(crop.get("zoom", 1.0)), 1.0)
	var region_size := window_size / (fill_scale * zoom)
	var spare_room := (texture_size - region_size).max(Vector2.ZERO)
	var focus := Vector2(clampf(float(crop.get("x", default_x)), 0.0, 1.0), clampf(float(crop.get("y", default_y)), 0.0, 1.0))
	return Rect2(spare_room * focus, region_size)

## Burns the card away (death / spent spell). The node frees itself.
func dissolve(delay := 0.0, edge := Color(1.0, 0.55, 0.15), dur := 0.75) -> void:
	if _dissolve == null:
		_dissolve = load("res://scripts/ui/shaders/dissolve.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _dissolve
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("edge_color", edge)
	m.set_shader_parameter("progress", 0.0)
	material = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_interval(delay)
	if _shield_dome != null: # the dome has its own shader, so it would not burn with the card
		tw.tween_callback(_shield_dome.hide)
	if _indestructible_glow != null: # same for the steel glow
		tw.tween_callback(_indestructible_glow.hide)
	if _rapidez_sparks != null: # and for the Rapidez sparks
		tw.tween_callback(_rapidez_sparks.hide)
	if pacifist_ribbons:
		tw.tween_callback(func(): pacifist_ribbons = false)
	if _fragment_aura != null: # and for the Fragmentos cracks
		tw.tween_callback(_fragment_aura.hide)
	tw.tween_property(m, "shader_parameter/progress", 1.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

## Banished from the field: the card drains pale, spins and shrinks while a hole closes over
## it, instead of burning away like a death. The node frees itself.
func banish(delay := 0.0, edge := Color(0.8, 0.7, 1.0), dur := 0.9) -> void:
	if _banish == null:
		_banish = load("res://scripts/ui/shaders/banish.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _banish
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("edge_color", edge)
	m.set_shader_parameter("progress", 0.0)
	material = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_interval(delay)
	if _shield_dome != null: # the dome has its own shader, so it would not fade with the card
		tw.tween_callback(_shield_dome.hide)
	if _indestructible_glow != null: # same for the steel glow
		tw.tween_callback(_indestructible_glow.hide)
	if _rapidez_sparks != null: # and for the Rapidez sparks
		tw.tween_callback(_rapidez_sparks.hide)
	if pacifist_ribbons:
		tw.tween_callback(func(): pacifist_ribbons = false)
	if _fragment_aura != null: # and for the Fragmentos cracks
		tw.tween_callback(_fragment_aura.hide)
	tw.tween_property(m, "shader_parameter/progress", 1.0, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(queue_free)
	var st := create_tween()
	st.tween_interval(delay)
	st.tween_property(self, "scale", scale * 0.55, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	st.parallel().tween_property(self, "rotation", rotation + 0.5, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)

## The chains close over the card (it has just become forbidden to play): they whip in from the corners,
## the padlock drops and snaps shut, and the card jolts. `delay` staggers several cards locking at once.
func play_lock_in(delay := 0.0) -> void:
	if _lock_tween != null:
		_lock_tween.kill()
	locked = true
	lock_in = 0.0
	lock_release = 0.0
	_lock_tween = create_tween()
	_lock_tween.tween_interval(delay)
	var seconds := ChainLockFx.LOCK_IN_SECONDS
	_lock_tween.tween_property(self, "lock_in", ChainLockFx.SNAP_AT, seconds * ChainLockFx.SNAP_AT)
	_lock_tween.tween_callback(_jolt_from_lock)
	_lock_tween.tween_property(self, "lock_in", 1.0, seconds * (1.0 - ChainLockFx.SNAP_AT))

## The restriction is over: the shackle springs open and the chains fall away.
func play_unlock() -> void:
	if _lock_tween != null:
		_lock_tween.kill()
	locked = true # stays drawn while it falls away
	lock_in = 1.0
	lock_release = 0.0
	_lock_tween = create_tween()
	_lock_tween.tween_property(self, "lock_release", 1.0, ChainLockFx.RELEASE_SECONDS).set_ease(Tween.EASE_IN)
	_lock_tween.tween_callback(func():
		locked = false
		lock_release = 0.0)

## Someone tugged at a chained card: the padlock jerks and the chains shiver, with a metallic rattle.
func rattle_lock() -> void:
	if not locked:
		return
	lock_rattle = 1.0
	create_tween().tween_property(self, "lock_rattle", 0.0, ChainLockFx.RATTLE_SECONDS)
	# Looked up by path instead of naming the Sfx autoload: CardView is also loaded by the headless tests,
	# where autoload names don't exist when the script compiles.
	var sound_player := get_node_or_null("/root/Sfx")
	if sound_player != null:
		sound_player.play("chain_rattle")

## Where a flying card is right now: "offset" (moved up and sideways), "height" (0 = on the table,
## 1 = at its highest) and "grow" (scale). Driven by the clock and the card's uid, so every flyer
## breathes at its own pace and a re-rendered view continues exactly where the old one was.
func _float_motion() -> Dictionary:
	if _float_strength <= 0.0:
		return {"offset": Vector2.ZERO, "height": 0.0, "grow": 1.0}
	var seconds := Time.get_ticks_msec() / 1000.0
	var phase := float(uid) * 2.399 # golden angle: neighbours never move in step
	# two slow waves per direction with periods that never line up: the path is a loop that keeps changing shape
	var breath := sin(seconds * TAU / 4.6 + phase) * 0.7 + sin(seconds * TAU / 8.9 + phase * 1.7) * 0.3 # -1..1
	var sway := sin(seconds * TAU / 6.1 + phase * 0.6) * 0.7 + sin(seconds * TAU / 11.3 + phase * 2.3) * 0.3 # -1..1
	var lift := FLOAT_LIFT + breath * FLOAT_BOB
	var height := _float_strength * lift / (FLOAT_LIFT + FLOAT_BOB)
	return {
		"offset": Vector2(sway * size.x * FLOAT_SWAY * _float_strength, -_float_strength * lift * size.y),
		"height": height,
		"grow": 1.0 + FLOAT_GROW * height,
	}

## The shadow of a flying card, cast on the table where the card would rest: the higher the card,
## the farther the shadow falls (light from the upper left), the smaller, lighter and softer it gets.
func _draw_float_shadow(ground_origin: Vector2, height: float, sideways: float, rad: float, s: float) -> void:
	if height <= 0.0:
		return
	var fall := (Vector2(0.06, 0.16) * _face_size * height).rotated(-rotation) # tapped cards lie sideways, the light does not turn
	fall.x += sideways * 0.85 # the shadow slides along under the card
	var shadow_size := _face_size * (1.0 - 0.05 * height)
	var shadow_rect := Rect2(ground_origin + (_face_size - shadow_size) / 2.0 + fall, shadow_size)
	var blur := (4.0 + 10.0 * height) * s
	var layers := 5
	for layer in layers:
		var spread := blur * (float(layer) / (layers - 1) - 0.4)
		_rrect_fill(shadow_rect.grow(spread), rad + maxf(spread, 0.0), Color(0, 0, 0, 0.14 * (1.0 - 0.3 * height)))
	# a faint cool glow on the table under the card: the air holding it up
	var air_center := ground_origin + _face_size / 2.0 + fall * 0.5
	var air_color: Color = BADGES["voo"]
	for radius_factor in [0.37, 0.57]:
		var radius: float = _face_size.x * radius_factor
		_draw_ellipse(air_center, Vector2(radius, radius * 0.45), Color(air_color, 0.06 * height))

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for step in 28:
		var angle := TAU * step / 28.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)

## The small knock the card takes when the shackle slams shut.
func _jolt_from_lock() -> void:
	var unit := size.x / BASE.x
	var jolt := create_tween()
	jolt.tween_property(self, "shake", Vector2(0, 3.0) * unit, 0.04)
	jolt.tween_property(self, "shake", Vector2(-1.5, -1.0) * unit, 0.05)
	jolt.tween_property(self, "shake", Vector2.ZERO, 0.08)

# ---------------------------------------------------------------- drawing

var badge_only := "" ## tools/render_speed_badges.gd: draw just this speed seal, centered

## Returns a finished picture only when the card can be shown without rotating it. A trigger proc
## (pop > 1) keeps the picture and just enlarges it for a moment: its rim light and ring are live layers
## drawn around and over the face, so the whole face no longer has to be redrawn shape by shape.
func _find_ready_photo(pop: float) -> CardPhotoStudio.Photo:
	if not GraphicsQuality.bake_card_faces or _is_headless or badge_only != "" or fatigue > 0 or _painting_photo or not is_inside_tree():
		_photo_in_use = null
		texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		CardPhotoStudio.withdraw(self)
		return null
	var render_transform := get_viewport().get_final_transform() * get_global_transform_with_canvas()
	var horizontal_scale := render_transform.x.length()
	var vertical_scale := render_transform.y.length()
	if horizontal_scale <= 0.001 or vertical_scale <= 0.001:
		_photo_in_use = null
		texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		CardPhotoStudio.withdraw(self)
		return null
	var turned := absf(render_transform.x.y) > 0.001 or absf(render_transform.y.x) > 0.001 \
		or absf(horizontal_scale - vertical_scale) > 0.001
	var moving := Engine.get_process_frames() - _last_motion_frame <= 2
	var pixel_scale := snappedf(maxf(horizontal_scale, vertical_scale), 0.001)
	if moving:
		# A flying card reuses the photo it already has, stretched, instead of redrawing everything each frame.
		if _photo_in_use != null and _photo_in_use.is_ready() and _photo_matches_card(_photo_in_use):
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			return _photo_in_use
		# With no photo yet, it asks for one at a rounded size that stays the same during the whole flight.
		pixel_scale = maxf(snappedf(pixel_scale, 0.25), 0.25)
	if not CardPhotoStudio.can_photograph(_face_size, pixel_scale):
		_photo_in_use = null
		texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		CardPhotoStudio.withdraw(self)
		return null
	var signature := {
		"card_id": card_id,
		"face_down": face_down,
		"face_size": _face_size,
		"pixel_scale": pixel_scale,
		"cost_override": cost_override,
		"snowball_level": snowball_level,
		"text_bonuses": text_bonuses,
		"commander_rules": commander_rules,
		"battlefield_stats_only": battlefield_stats_only,
		"inst": inst,
	}
	var photo := CardPhotoStudio.lookup(signature)
	if photo == null and _photo_in_use != null and _photo_in_use.is_ready() and _photo_in_use.signature == signature:
		photo = _photo_in_use
		CardPhotoStudio.keep(photo)
	if photo == null or not photo.is_ready():
		if not never_bake:
			CardPhotoStudio.request(self, signature)
		# Until the exact photo is ready, the previous one (stretched) still beats drawing everything live.
		if _photo_in_use != null and _photo_in_use.is_ready() and _photo_matches_card(_photo_in_use):
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			return _photo_in_use
		if _photo_in_use != null and not _photo_shows_card_data(_photo_in_use):
			CardPhotoStudio.forget(_photo_in_use) # the card changed for good: its viewport paints the new photo
		_photo_in_use = null
		texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		return null
	CardPhotoStudio.withdraw(self)
	_photo_in_use = photo
	# Cached faces are rendered at their final pixel size. Avoid the project's nearest-mipmap
	# default selecting a smaller level for thin lettering.
	# (while the picture is enlarged by the proc pop, smooth filtering hides the stretch)
	var exact_fit := is_equal_approx(pop, 1.0) and not moving and not turned
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if exact_fit else CanvasItem.TEXTURE_FILTER_LINEAR
	_photo_transform_seen = render_transform
	return photo

## True when the photo shows this card as it is now (only its size on screen may differ).
func _photo_matches_card(photo: CardPhotoStudio.Photo) -> bool:
	return photo.signature["face_size"] == _face_size and _photo_shows_card_data(photo)

## True when the photo shows this card's current cost, stats and side, whatever its size (a zoom only resizes it).
func _photo_shows_card_data(photo: CardPhotoStudio.Photo) -> bool:
	var taken: Dictionary = photo.signature
	return taken["card_id"] == card_id and taken["face_down"] == face_down \
		and taken["cost_override"] == cost_override and taken["snowball_level"] == snowball_level \
		and taken["text_bonuses"] == text_bonuses and taken["inst"] == inst \
		and bool(taken.get("commander_rules", false)) == commander_rules \
		and bool(taken.get("battlefield_stats_only", false)) == battlefield_stats_only

## Draws one of the two still parts captured by CardPhotoStudio.
func _draw_photo_slot(photo: CardPhotoStudio.Photo, slot: int) -> void:
	var pixel_scale: float = photo.signature["pixel_scale"]
	var padding := photo.padding_pixels / pixel_scale
	var source := Rect2(Vector2(0, slot * photo.slot_pixels.y), Vector2(photo.slot_pixels))
	var destination := Rect2(Vector2(-padding, -padding), Vector2(photo.slot_pixels) / pixel_scale)
	draw_texture_rect_region(photo.viewport.get_texture(), destination, source)

## The card is drawn in layers (the order is the stacking order):
##   1. live auras and the drop shadow       (_draw_live_auras)
##   2. frame, art window and art  (_draw_frame_and_art)
##   3. live overlays on the art: frost, stun, sickness, marks, veil  (_draw_live_art_overlays)
##   4. keywords, name, rules panel and gems (_draw_lettering_and_gems), then the live champion gem
##   5. shimmer, flash and dim               (_finish)
## Layers 2 and 4 never change while the card keeps the same data, so they are the parts that can be
## drawn from a cached picture instead of shape by shape.
func _draw() -> void:
	if domain_badge_only != "":
		var radius := minf(size.x, size.y) * 0.46
		_essence_badge(size / 2.0, radius, {"essence": domain_badge_only}, radius / 10.5)
		return
	if badge_only != "":
		_speed_badge(size / 2.0, badge_only, size.y / SPEED_PILL_HEIGHT)
		return
	if _painting_photo:
		_paint_photo_slots()
		return
	if static_stack_edge:
		_face_size = size
		var base_scale := size.x / BASE.x
		var stack_look := _face_look(base_scale, 10.0 * base_scale)
		# The shelf's front card can reuse the normal action rings without animating
		# or rebuilding the rest of its static stack face.
		if highlight.a > 0:
			_place_card_glow(Vector2.ZERO, 1.0, base_scale, stack_look)
		elif is_instance_valid(_card_glow):
			_card_glow.hide()
		_draw_frame_and_art(stack_look)
		return
	# a zoomed card is drawn at its final size (never stretched), growing around its pivot
	_face_size = (size * zoom).round()
	var zoom_shift := (pivot_offset * (1.0 - zoom)).round()
	var flight := _float_motion()
	var pop := (1.0 + 0.08 * proc) * float(flight["grow"]) ## scales around the center
	var ground_origin := zoom_shift + shake + lunge ## where the face would rest on the table
	var face_origin: Vector2 = ground_origin + flight["offset"] + _face_size / 2.0 * (1.0 - pop) ## where the face is drawn (the shield dome follows it)
	if fatigue > 0:
		_photo_in_use = null
		CardPhotoStudio.withdraw(self)
	var photo := _find_ready_photo(pop) if fatigue <= 0 else null
	if photo != null and _float_strength <= 0.0: # a flyer glides between pixels, or its slow motion would step
		var render_transform := get_viewport().get_final_transform() * get_global_transform_with_canvas()
		face_origin = render_transform.affine_inverse() * (render_transform * face_origin).round()
	if not face_down and fatigue <= 0 and shadow:
		var unit_scale := _face_size.x / BASE.x
		_draw_float_shadow(ground_origin, flight["height"], flight["offset"].x, 10.0 * unit_scale, unit_scale)
	_face_transform = Transform2D(0.0, Vector2(pop, pop), 0.0, face_origin)
	draw_set_transform_matrix(_face_transform)
	if face_down or fatigue > 0:
		_place_safeguard_veil(face_origin, pop, false)
		_place_champion_gem(face_origin, pop, 1.0, Color.WHITE, false)
	if (face_down or fatigue > 0) and _shield_dome != null:
		_shield_dome.visible = false
	if (face_down or fatigue > 0) and _indestructible_glow != null:
		_indestructible_glow.visible = false
	if (face_down or fatigue > 0) and _rapidez_sparks != null:
		_rapidez_sparks.visible = false
	if (face_down or fatigue > 0) and _pacifist_ribbons != null:
		_pacifist_ribbons.hide()
	if (face_down or fatigue > 0) and _fragment_aura != null:
		_fragment_aura.visible = false
	if fatigue > 0 and _card_glow != null:
		_card_glow.visible = false
	var s := _face_size.x / BASE.x
	var r := Rect2(Vector2.ZERO, _face_size)
	if fatigue > 0:
		_sync_battlefield_stats({})
		_draw_fatigue(r, s, 10.0 * s)
		return
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	var look := _face_look(s, 10.0 * s)
	var rad: float = look["rad"]
	_sync_battlefield_stats(look["cd"])
	_draw_live_auras(look)
	_place_card_glow(face_origin, pop, s, look)
	if photo != null:
		_draw_photo_slot(photo, 0)
	else:
		_draw_frame_and_art(look)
	if face_down:
		_finish(r, rad, s)
		return
	_draw_live_art_overlays(look, pulse, face_origin, pop)
	if photo != null:
		_draw_photo_slot(photo, 1)
	else:
		_draw_lettering_and_gems(look)
	if not battlefield_stats_only and inst.has("healing_goal") and not inst.get("board_healing_badge", false):
		_draw_healing_progress(s)
	_place_champion_gem(face_origin, pop, s, look["trim"], look["cd"].get("rarity", "") == "champion" and not look["is_token"])
	# forbidden to play: padlock and chains over the finished face, drawn live (they sway and glint)
	if locked:
		ChainLockFx.draw(self, Transform2D(0.0, Vector2(pop, pop), 0.0, face_origin), r, _body_outline(r, rad), s,
			_t, lock_in, lock_release, lock_rattle)
	_finish(r, rad, s)

func _draw_healing_progress(s: float) -> void:
	var goal := maxi(1, int(inst["healing_goal"]))
	var healed := int(inst.get("healing_progress", 0))
	var center := Vector2(_face_size.x / 2.0, _face_size.y - 17.0 * s)
	var pill := Rect2(center - Vector2(28, 11) * s, Vector2(56, 22) * s)
	var ink := Color("#c5eee4")
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#10272d")
	style.border_color = Color("#68bbaa")
	style.set_border_width_all(maxi(1, roundi(s)))
	style.set_corner_radius_all(maxi(2, roundi(7.0 * s)))
	draw_style_box(style, pill)
	_text(ThemeDB.fallback_font, "%d/%d" % [healed, goal], center - Vector2(0, 1.0 * s), 17.0 * s, ink)
	if healed > 0:
		var inner := pill.grow(-4.0 * s)
		draw_line(inner.position + Vector2(0, inner.size.y), inner.position + Vector2(inner.size.x * clampf(float(healed) / goal, 0.0, 1.0), inner.size.y), Color("#71d9b9"), maxf(1.0, s), true)


## Paints the static frame/art and lettering/gems into separate vertically stacked photo slots.
func _paint_photo_slots() -> void:
	var scale_factor := _face_size.x / BASE.x
	var look := _face_look(scale_factor, 10.0 * scale_factor)
	_face_transform = Transform2D(0.0, Vector2(_photo_padding, _photo_padding))
	draw_set_transform_matrix(_face_transform)
	_draw_frame_and_art(look)
	if not face_down:
		_face_transform = Transform2D(0.0, Vector2(_photo_padding, _photo_padding + _photo_slot_height))
		draw_set_transform_matrix(_face_transform)
		_draw_lettering_and_gems(look)

## Everything the layers need to know about how this card looks, worked out from its data only
## (never from time, hover or highlights). Also sets `_chamfer_frame` and `_art_window`.
func _face_look(s: float, rad: float) -> Dictionary:
	var r := Rect2(Vector2.ZERO, _face_size)
	var cd: Dictionary = {} if face_down else CardDB.card_for(card_id, inst)
	var keys: Array = ["back"] if face_down else _style_keys(cd)
	var styles: Array = []
	for key in keys:
		styles.append(STYLES[key]) ## several domains: the frame is cut into one band per domain
	var trim := _average_style_color(styles, "trim")
	if cd.get("rarity", "") == "champion":
		trim = GOLD_TRIM ## champions keep their essence frame, finished in gold
	var glow := _average_style_color(styles, "glow")
	var is_token: bool = not face_down and cd.get("token", false)
	var is_artifact: bool = not face_down and cd.get("type") == "artifact"
	var death_ward_active: bool = not face_down and cd.get("death_ward", false)
	_chamfer_frame = is_artifact
	_token_face = is_token
	# Extended art is the default for every revealed type, including placeholders and tokens.
	var full_art := not face_down
	_spell_face = not face_down and cd.get("type", "") == "spell"
	if _spell_face:
		var primary := String(CardDB.essences_of(cd)[0])
		trim = Color("#c9a2f8") if primary == "tormenta" else Color(STYLES.get(primary, STYLES["neutra"])["trim"])
	elif full_art and cd.get("rarity", "") == "champion":
		trim = _average_style_color(styles, "trim")
	var art := Rect2()
	var window_kind := ""
	if not face_down:
		if _spell_face:
			var border := _face_size / BASE * 3.0
			art = Rect2(border, _face_size - border * 2.0)
			window_kind = "spell"
			_art_window = SPELL_FRAME.outline(r, 3.0)
		else:
			var border := FULL_ART_BORDER
			art = r.grow(-border * s)
			window_kind = "full"
			if _token_face:
				window_kind = "token"
				art = r.grow(-3.8 * s)
				_art_window = TOKEN_FRAME.outline(art)
			else:
				_art_window = _rrect_pts(art, rad - border * s)
	return {"s": s, "r": r, "rad": rad, "cd": cd, "styles": styles, "trim": trim, "glow": glow,
		"is_token": is_token, "is_artifact": is_artifact, "death_ward": death_ward_active, "full_art": full_art,
		"art": art, "window_kind": window_kind}

## Layer 1: drop shadow and the trigger flash around the frame (the animated rings are in _place_card_glow).
func _draw_live_auras(look: Dictionary) -> void:
	var s: float = look["s"]
	var r: Rect2 = look["r"]
	var rad: float = look["rad"]

	# drop shadow, deeper when the card is lifted
	if shadow:
		var depth := (12.0 if hovered else 4.0) * s
		var resting := 1.0 - _float_strength # a flyer's shadow is on the table instead (_draw_float_shadow)
		for i in (5 if resting > 0.0 else 0):
			var g := r.grow((i * 2.2 + 1) * s)
			g.position.y += depth
			if _token_face:
				draw_colored_polygon(TOKEN_FRAME.outline(g), Color(0, 0, 0, 0.11 * resting))
			else:
				_rrect_fill(g, rad + i * 2 * s, Color(0, 0, 0, 0.11 * resting))
	# trigger proc: hot rim light, plus a ring pulsing out of the frame
	if proc > 0:
		for i in 5:
			_body_rim(r.grow((1.5 + i * 2.4) * s), rad + i * 2 * s, Color(proc_color.lightened(0.25 - i * 0.05), (0.95 - i * 0.18) * proc), 2.6 * s)
	if proc_wave > 0 and proc_wave < 1:
		var k := 1.0 - pow(1.0 - proc_wave, 3.0)
		_body_rim(r.grow((3 + 30 * k) * s), rad + 12 * k * s, Color(TRIGGER_COL.lightened(0.35), 0.85 * pow(1.0 - proc_wave, 1.5)), (3.2 - 2.2 * k) * s)

## Layer 2 (still): frame, art window, art, shading and outline.
func _draw_frame_and_art(look: Dictionary) -> void:
	var s: float = look["s"]
	var r: Rect2 = look["r"]
	var rad: float = look["rad"]
	var cd: Dictionary = look["cd"]
	var styles: Array = look["styles"]
	var trim: Color = look["trim"]
	var is_token: bool = look["is_token"]
	var is_artifact: bool = look["is_artifact"]
	var full_art: bool = look["full_art"]
	var art: Rect2 = look["art"]
	var window_kind: String = look["window_kind"]

	if _spell_face:
		_draw_spell_metal(trim, false)
	elif is_token:
		TOKEN_FRAME.frame(self, r, trim, s)
	else:
		# frame: gradient body, dark outer edge, metal trim with bevel
		var frame_styles: Array = []
		for style in styles:
			frame_styles.append(_bright_border_style(style) if full_art else style)
		if frame_styles.size() < 2:
			_rrect_grad(r, rad, Color(frame_styles[0]["top"]), Color(frame_styles[0]["bot"]))
		else:
			_rrect_grad_split(r, rad, frame_styles, s)
		_rrect_line(r.grow(-0.5 * s), rad, Color("#07060a"), 1.6 * s)
		if not full_art: # (a full-art card has no room for the inner metal line: the art starts right inside the border)
			_rrect_line(r.grow(-2.6 * s), rad - 2 * s, Color(trim, 0.85), 1.1 * s)
		if is_artifact:
			# artifact: a second engraved line inside the trim, like a plate
			_rrect_line(r.grow(-5.0 * s), rad - 4 * s, Color(trim, 0.4), 0.8 * s)
		draw_line(Vector2(rad, 1.6 * s), Vector2(_face_size.x - rad, 1.6 * s), Color(1, 1, 1, 0.3), 1.0 * s)

	if face_down:
		_draw_back(r, s, trim)
		return

	var col := Color(CardDB.essence(CardDB.essences_of(cd)[0])["color"])
	if window_kind == "rect":
		draw_rect(art.grow(1.5 * s), Color("#07060a"))
	elif window_kind not in ["full", "spell", "token"]:
		draw_colored_polygon(Geometry2D.offset_polygon(_art_window, 1.5 * s)[0], Color("#07060a"))
	var art_crop: Dictionary = cd.get("art_crop", {})
	var tex := _art_for_window(cd.get("art", ""), art.size.x, maxf(float(art_crop.get("zoom", 1.0)), 1.0))
	if tex:
		var ts := tex.get_size()
		var source := art_source_rect(ts, art.size, cd.get("art_crop", {}))
		var k := art.size.x / source.size.x ## texture pixels -> screen pixels
		if window_kind == "rect":
			draw_texture_rect_region(tex, art, source)
		else:
			# the art is cut to the window shape: every corner of the polygon picks its spot in the texture
			var uvs := PackedVector2Array()
			for p in _art_window:
				uvs.append((source.position + (p - art.position) / k) / ts)
			draw_polygon(_art_window, PackedColorArray([Color.WHITE]), uvs, tex)
	else:
		_placeholder(art, cd, col, s)
	# inner shading at the top and bottom of the window
	if full_art:
		_draw_full_art_shading(art, s)
	else:
		_window_vgrad(Rect2(art.position, Vector2(art.size.x, 14 * s)), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0))
		_window_vgrad(Rect2(art.position + Vector2(0, art.size.y - 22 * s), Vector2(art.size.x, 22 * s)), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55))
	if window_kind == "rect":
		draw_rect(art.grow(0.5 * s), Color(trim, 0.9), false, 1.2 * s)
	else:
		var outline := Geometry2D.offset_polygon(_art_window, 0.5 * s)[0]
		var outline_trim := _average_style_color(styles, "frame_trim", "trim") if full_art and not _spell_face else trim
		draw_polyline(outline + PackedVector2Array([outline[0]]), Color(outline_trim, 0.9), 1.2 * s, true)

	if _spell_face:
		_draw_spell_metal(trim, true)
	elif is_token:
		TOKEN_FRAME.engraving(self, trim, s)

func _draw_spell_metal(trim: Color, engraving: bool) -> void:
	var design_transform := Transform2D(0.0, _face_size / BASE, 0.0, Vector2.ZERO)
	draw_set_transform_matrix(_face_transform * design_transform)
	if engraving:
		SPELL_FRAME.draw_details(self, trim)
		SPELL_FRAME.draw_seal(self, trim)
	else:
		SPELL_FRAME.draw_frame(self, trim)
	draw_set_transform_matrix(_face_transform)

func _body_outline(rect: Rect2, rad: float) -> PackedVector2Array:
	if _token_face:
		return TOKEN_FRAME.outline(rect)
	return SPELL_FRAME.outline(rect) if _spell_face else _rrect_pts(rect, rad)

func _body_rim(rect: Rect2, rad: float, color: Color, width: float) -> void:
	var points := _body_outline(rect, rad)
	draw_polyline(points + PackedVector2Array([points[0]]), color, width, true)

## Layer 3 (live): effects that sit on the art and change with time or with the card's state.
func _draw_live_art_overlays(look: Dictionary, pulse: float, face_origin: Vector2, pop: float) -> void:
	var s: float = look["s"]
	var art: Rect2 = look["art"]
	_place_life_strike_glow(face_origin, pop, s, bool(look["is_token"]))

	# the shield dome (shield_dome.gdshader): the GPU animates it, the card stays still
	_place_shield_dome(face_origin, pop, s, inst.get("shield", false), inst.get("magic_shield", false), inst.get("supreme_shield", false))
	_place_safeguard_veil(face_origin, pop, inst.has("damage") and _keywords(look["cd"]).has("salvaguarda"))
	_place_indestructible_glow(face_origin, pop, s, _is_indestructible_now())
	_place_rapidez_sparks(face_origin, pop, s, rapidez_sparks and not face_down and fatigue <= 0)
	_place_pacifist_ribbons(face_origin, pop, s)
	_place_spiritual_dodge(face_origin, pop)
	_place_fragment_aura(face_origin, pop, s, int(inst.get("fragments", 0)) if not face_down and fatigue <= 0 else 0)
	if inst.has("frozen"):
		_draw_frost(art, s)
	if inst.has("stunned"):
		_draw_stun(art, s)
	if inst.get("summoning_sick", false):
		_draw_summoning_sickness(art, s)
	if inst.get("tide_mark", false):
		draw_arc(art.get_center() + Vector2(0, art.size.y * 0.32), art.size.x * 0.3, PI * 1.15, PI * 1.85, 24, Color("#6fd0ff", 0.85), 2 * s, true)
	_draw_dot_badges(art, s, pulse)
	if inst.has("condemned_turn"):
		# a dark violet veil over the art, then the skull medallion on the upper-right corner
		draw_colored_polygon(_art_window, Color("#2a0a4a", 0.28))
		_doom_badge(Vector2(art.end.x - 11 * s, art.position.y + 11 * s), 10 * s, s)


## UCLA 3's ready Mobility ribbons, kept as a single shader so the face can stay baked.
func _place_spiritual_dodge(face_origin: Vector2, pop: float) -> void:
	if not spiritual_dodge_active or face_down:
		if is_instance_valid(_spiritual_dodge):
			_spiritual_dodge.hide()
		return
	if not is_instance_valid(_spiritual_dodge):
		_spiritual_dodge = ColorRect.new()
		_spiritual_dodge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_spiritual_dodge.z_index = 5
		var wind := ShaderMaterial.new()
		wind.shader = load("res://scripts/ui/shaders/mobility_wind.gdshader")
		_spiritual_dodge.material = wind
		add_child(_spiritual_dodge)
	_spiritual_dodge.position = face_origin
	_spiritual_dodge.size = _face_size * pop
	_spiritual_dodge.show()


func _place_life_strike_glow(face_origin: Vector2, pop: float, s: float, is_token: bool) -> void:
	if face_down or not inst.get("combat_life_highlight", false):
		if is_instance_valid(_life_strike_glow):
			_life_strike_glow.hide()
		return
	if _life_strike_material == null:
		_life_strike_material = ShaderMaterial.new()
		_life_strike_material.shader = load("res://scripts/ui/shaders/life_strike_gem.gdshader")
	if not is_instance_valid(_life_strike_glow):
		_life_strike_glow = ColorRect.new()
		_life_strike_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_life_strike_glow.material = _life_strike_material
		add_child(_life_strike_glow)
	var center := _combat_stat_center(s, is_token, true) + Vector2(-5.2, 0) * s * COMBAT_BADGE_SCALE
	# Extend beyond the gem: the board cards are small and the cue must read at playing distance.
	var radius := 39.0 * s * pop
	var visual_center := face_origin + center * pop
	if battlefield_stats_only and is_instance_valid(_battlefield_stats) and _battlefield_stats.visible:
		visual_center = _battlefield_stats.transform * Vector2(17, 0)
	_life_strike_glow.position = visual_center - Vector2.ONE * radius
	_life_strike_glow.size = Vector2.ONE * radius * 2.0
	_life_strike_glow.show()

## Layer 4 (still): keywords, tribe, name, rules panel, seals and the stat gems.
func _draw_lettering_and_gems(look: Dictionary) -> void:
	var s: float = look["s"]
	var cd: Dictionary = look["cd"]
	var trim: Color = look["trim"]
	var is_token: bool = look["is_token"]
	var full_art: bool = look["full_art"]
	var art: Rect2 = look["art"]
	_kw_badges(art, cd, s, full_art)

	if not battlefield_stats_only:
		if full_art: # champions: tribe + element are just lettering on the shaded art, no plate
			var tribe_label := String({"enchantment": "ENCANTAMENTO", "provision": "PROVISÃO"}.get(cd.get("type"), CardDB.tribe_and_element_label(cd).to_upper()))
			if tribe_label != "":
				var tribe_font := UITheme.font("bold")
				var tribe_size := _fit(tribe_font, tribe_label, 8.0 * s, art.size.x - 16 * s)
				var tribe_color := Color("#d3f5ff") if not String(cd.get("tribe_display", "")).strip_edges().is_empty() else Color("#e9dcc0")
				_text(tribe_font, tribe_label, Vector2(_face_size.x / 2, _face_size.y * (98.0 / BASE.y) + tribe_size * 0.36), tribe_size, tribe_color)

		if full_art: # champions keep the official style: centred name over the art, cost badge in the corner
			_draw_full_art_name(cd["name"], s, trim)
		else:
			_draw_top_name_plate(cd["name"], look)
			_draw_bottom_type_plate(cd, look)
			if look["window_kind"] == "rect": # the corner diamonds sit on top of the plate's corners
				for corner: Vector2 in [art.position, Vector2(art.end.x, art.position.y)]:
					_diamond(corner, 3.2 * s, trim)

		# As in UCLA 3, the spell seal owns the lower face. Rules remain in the inspect overlay,
		# where even long text and live values stay readable.
		if cd["type"] == "spell":
			var spell_sy := _face_size.y / BASE.y
			_text(UITheme.font("heavy"), "FEITIÇO", Vector2(_face_size.x / 2.0, 159.0 * spell_sy), 7.5 * minf(s, spell_sy), Color("#c7d5df"))
		else:
			var panel := Rect2(Vector2(10, 126 if full_art else 127) * s, Vector2(BASE.x - 20, 34 if full_art else 33) * s)
			if not full_art: # on a full-art card the keyword tags sit straight on the shaded art
				_rrect_fill(panel, 4 * s, Color(0, 0, 0, 0.38))
				_rrect_line(panel, 4 * s, Color(trim, 0.25), 1 * s)
				_draw_panel_watermark(panel, cd, s)
			var lines := _panel_lines(cd)
			var bf := UITheme.font("bold")
			if lines.is_empty() and cd["type"] == "artifact" and not full_art:
				# no tag to show (the effect is a plain "Ao Entrar"): the rules text itself fills the panel, as on a spell,
				# leaving room at the right for the durability shield
				var text_rect := panel.grow_individual(-3 * s, -1 * s, -(14.0 if cd.has("durability") else 3.0) * s, -1 * s)
				_wrapped_text(bf, face_rules_text(cd), text_rect, 11.0 * s, 6.0 * s, Color("#f1e8d4"))
			# keyword / trigger tags: as big as the panel allows (a bigger size beats perfect proportions on a phone)
			var tag_font_size := 13.0 * s
			var tag_line_height := 13.5 * s
			var unit_tags: bool = cd["type"] == "unit"
			var ly := panel.get_center().y + (0.0 if unit_tags else 4.0) * s - (lines.size() - 1) * tag_line_height / 2.0
			if not (full_art and cd["type"] == "unit" and _draw_compact_long_tag_pair(bf, lines, panel, s)):
				for ln in lines:
					var room := panel.size.x - 12 * s
					if unit_tags:
						room = _combat_tag_room(room, ly, bf, tag_font_size, s, is_token)
					_text_segments(bf, ln, Vector2(_face_size.x / 2, ly), tag_font_size, room)
					ly += tag_line_height

	# rarity or token seal on the bottom edge, crest on the top edge
	if is_token:
		_token_seal(Vector2(_face_size.x / 2, _face_size.y - 10 * s), 4.8 * s, trim) # fichas have no rarity
	elif cd["rarity"] != "champion": # (the champion gem is animated: _draw adds it live)
		draw_rarity_gem(self, Vector2(_face_size.x / 2, _face_size.y - 3 * s), 5.5 * s, cd["rarity"], trim, _t)
	if not _spell_face and not is_token:
		_diamond(Vector2(_face_size.x / 2, 2.5 * s), 3.5 * s, trim)

	if not battlefield_stats_only:
		# gems
		var cost: int = cost_override if cost_override >= 0 else int(cd["cost"])
		var cost_col := cost_number_color(cost, int(cd["cost"]))
		if is_token:
			pass # tokens are conjured, never paid for from hand
		elif _spell_face:
			var badge_scale := minf(s, _face_size.y / BASE.y)
			_gem("orb", Vector2(14, 14) * (_face_size / BASE), 13 * badge_scale, COST_COL, str(cost), cost_col, badge_scale)
			_speed_badge(Vector2(_face_size.x - 9.0 * s, 15.0 * badge_scale), String(cd.get("speed", "lento")), 0.72 * badge_scale, true)
		elif full_art:
			_gem("orb", Vector2(BASE.x - 14, 14) * s, 13 * s, COST_COL, str(cost), cost_col, s)
		else:
			_gem("orb", Vector2(art.end.x - 9 * s, art.position.y - TOP_PLATE_HEIGHT * s / 2), 11 * s, COST_COL, str(cost), cost_col, s)
	if cd["type"] == "unit":
		if battlefield_stats_only:
			return # the live layer supplies the upright badge in both baked and live modes
		var stats := _unit_face_stats(cd)
		_draw_combat_badge(_combat_stat_center(s, is_token, false), false, str(stats[0]), stats[2], s)
		_draw_combat_badge(_combat_stat_center(s, is_token, true), true, str(stats[1]), stats[3], s)
	elif cd.has("durability"):
		# the points left on the field (equipment included), the total everywhere else
		_durability_icon(Vector2(_face_size.x - 14 * s, _face_size.y - 15 * s), 12.5 * s, s, int(inst.get("durability_left", cd["durability"])), JSON.stringify(cd).contains("durability_cost"))

# Each plate has its own silhouette; the glyph distinguishes the stat without hue.
const COMBAT_BADGE_SCALE := 0.85
const COMBAT_BADGE_INSET := 16.0
const COMBAT_BADGE_TOKEN_INSET := 25.0
const COMBAT_BADGE_SHADOW_HALF_WIDTH := 17.6
const COMBAT_BADGE_HALF_HEIGHT := 11.0
const _ATTACK_PLATE := [Vector2(-12, -11), Vector2(10, -11), Vector2(17, -6), Vector2(17, 7), Vector2(10, 11), Vector2(-12, 11), Vector2(-17, 6), Vector2(-17, -6)]
const _LIFE_PLATE := [Vector2(-11, -10), Vector2(-4, -11), Vector2(9, -11), Vector2(15, -8), Vector2(17, -3), Vector2(16, 5), Vector2(12, 9), Vector2(6, 11), Vector2(-11, 11), Vector2(-17, 7), Vector2(-17, -6)]
const _SWORD_GLYPH := [Vector2(0, -7), Vector2(2.2, -4.1), Vector2(1.65, 1.3), Vector2(4.25, 1.3), Vector2(4.25, 3.2), Vector2(1.2, 3.2), Vector2(1.2, 6.0), Vector2(-1.2, 6.0), Vector2(-1.2, 3.2), Vector2(-4.25, 3.2), Vector2(-4.25, 1.3), Vector2(-1.65, 1.3), Vector2(-2.2, -4.1)]
const _HEART_GLYPH := [Vector2(0, -3.0), Vector2(2.0, -5.0), Vector2(4.15, -5.0), Vector2(5.65, -3.15), Vector2(5.65, -0.75), Vector2(4.25, 1.45), Vector2(0, 5.9), Vector2(-4.25, 1.45), Vector2(-5.65, -0.75), Vector2(-5.65, -3.15), Vector2(-4.15, -5.0), Vector2(-2.0, -5.0)]


func _combat_stat_center(s: float, token: bool, life: bool) -> Vector2:
	var inset := (COMBAT_BADGE_TOKEN_INSET if token else COMBAT_BADGE_INSET) * s
	return Vector2(_face_size.x - inset if life else inset, _face_size.y - (26.0 if token else 15.0) * s)


## Keep outlined tags out of the badge silhouette, including thick text at inspection zoom.
func _combat_tag_room(panel_room: float, baseline: float, font: Font, fs: float, s: float, token: bool) -> float:
	var center := _combat_stat_center(s, token, false)
	var top := center.y - COMBAT_BADGE_HALF_HEIGHT * COMBAT_BADGE_SCALE * s
	var outline_pad := maxf(2.0, fs * 0.20) + 0.75 * s
	if baseline + font.get_descent(maxi(1, int(fs))) + outline_pad < top:
		return panel_room
	var occupied := center.x + COMBAT_BADGE_SHADOW_HALF_WIDTH * COMBAT_BADGE_SCALE * s + outline_pad
	return minf(panel_room, _face_size.x - 2.0 * occupied)


func _stat_points(shape: Array, center: Vector2, scale_px: float, inset := 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Vector2 in shape:
		points.append(center + point * (scale_px * inset))
	return points


## Same corner footprint on every face. Static geometry: no extra material, node or per-frame effect.
func _draw_combat_badge(c: Vector2, life: bool, value: String, ink: Color, s: float) -> void:
	s *= COMBAT_BADGE_SCALE
	var shape := _LIFE_PLATE if life else _ATTACK_PLATE
	var rim_top := Color("#c5e4b7") if life else Color("#ffd4a8")
	var rim_base := Color("#315a4c") if life else Color("#71332b")
	var enamel_top := Color("#285848") if life else Color("#6e322a")
	var enamel_base := Color("#081d18") if life else Color("#260e13")
	var metal := _stat_points(shape, c, s)
	var enamel := _stat_points(shape, c, s, 0.85)
	draw_colored_polygon(_stat_points(shape, c + Vector2(0, 1.55) * s, s, 1.035), Color("#08070b"))
	var metal_colors := PackedColorArray()
	var enamel_colors := PackedColorArray()
	for point: Vector2 in shape:
		var t := clampf((point.y + 11.0) / 22.0, 0.0, 1.0)
		metal_colors.append(rim_top.lerp(rim_base, t))
		enamel_colors.append(enamel_top.lerp(enamel_base, t))
	draw_polygon(metal, metal_colors)
	draw_polygon(enamel, enamel_colors)
	enamel.append(enamel[0])
	draw_polyline(enamel, Color(0.035, 0.027, 0.03, 0.95), maxf(0.65, s * 0.8), true)
	var icon_center := c + Vector2(10.1 if life else -10.1, 0) * s
	var glyph := _HEART_GLYPH if life else _SWORD_GLYPH
	var icon_ink := Color("#bdf0b7") if life else Color("#ffcfab")
	draw_colored_polygon(_stat_points(glyph, icon_center + Vector2(0, 0.95) * s, s, 1.075), Color("#090b10"))
	draw_colored_polygon(_stat_points(glyph, icon_center, s), icon_ink)
	var divider := c.x + (3.4 if life else -3.4) * s
	draw_line(Vector2(divider, c.y - 6.1 * s), Vector2(divider, c.y + 6.1 * s), Color(rim_top, 0.32), maxf(0.65, 0.8 * s), true)
	var font := UITheme.font("heavy")
	var px := maxi(5, roundi(20.0 * s))
	var room := maxf(6.0, 20.0 * s)
	while px > 5 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var baseline := c.y + (font.get_ascent(px) - font.get_descent(px)) * 0.5 - 0.25 * s
	var at := Vector2(c.x + (5.2 if not life else -5.2) * s - width * 0.5, baseline)
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(1, roundi(2.0 * s)), Color("#08090d"))
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## Same printed/current values and same independent color rules for both badge styles.
func _unit_face_stats(cd: Dictionary) -> Array:
	var atk: int = int(cd["atk"])
	var hp: int = int(cd["hp"])
	var atk_col := Color.WHITE
	var hp_col := Color.WHITE
	if inst.has("damage"):
		var intrinsic_atk := int(inst.get("intrinsic_atk", 0))
		var live_atk: int = max(0, inst["atk"] + intrinsic_atk + inst["temp_atk"] + int(inst.get("temp_atk_until_next_turn", 0)) + int(inst.get("bonus_atk", 0)) + int(inst.get("fragments", 0)))
		atk_col = stat_value_color(live_atk, atk + intrinsic_atk)
		atk = live_atk
		var intrinsic_hp := int(inst.get("intrinsic_hp", 0))
		var live_max_hp: int = inst["hp"] + intrinsic_hp + int(inst.get("bonus_hp", 0)) + int(inst.get("temp_hp", 0)) + int(inst.get("temp_hp_until_next_turn", 0))
		hp_col = Color("#ff8a80") if inst["damage"] > 0 else (Color("#a8ffa0") if live_max_hp > hp + intrinsic_hp else Color.WHITE)
		hp = max(0, live_max_hp - inst["damage"])
	elif not inst.get("permanent_buffs", {}).is_empty() or inst.has("lasting_growth_atk"):
		var persistent: Dictionary = inst.get("permanent_buffs", {})
		atk += int(persistent.get("atk", 0)) + int(inst.get("lasting_growth_atk", 0))
		hp += int(persistent.get("hp", 0)) + int(inst.get("lasting_growth_hp", 0))
		atk_col = Color("#a8ffa0") if atk > int(cd["atk"]) else Color.WHITE
		hp_col = Color("#a8ffa0") if hp > int(cd["hp"]) else Color.WHITE
	return [atk, hp, atk_col, hp_col]


## A short first tag and an unusually long second tag can use three close, optically
## aligned lines. The upper half of the long tag can use the width above the gems.
func _draw_compact_long_tag_pair(font: Font, lines: Array, panel: Rect2, s: float) -> bool:
	if lines.size() != 2 or lines[1].size() != 1:
		return false
	var lower_room := _combat_tag_room(panel.size.x - 10.0 * s, panel.position.y + 24.0 * s, font, 10.0 * s, s, false)
	var label: String = lines[1][0][0]
	var words := label.split(" ", false)
	if words.size() < 4 or _tag_width(font, label, int(7.5 * s)) <= lower_room:
		return false
	var upper_room := panel.size.x - 10.0 * s
	var first := " · ".join(lines[0].map(func(segment): return segment[0]))
	if _tag_width(font, first, int(10.0 * s)) > upper_room:
		return false
	var chosen_upper := ""
	var chosen_lower := ""
	var chosen_size := 0
	for px in range(int(10.0 * s), maxi(6, int(7.5 * s)) - 1, -1):
		var best_balance := INF
		for split_at in range(2, words.size() - 1):
			var upper := " ".join(words.slice(0, split_at))
			var lower := " ".join(words.slice(split_at))
			var upper_width := _tag_width(font, upper, px)
			var lower_width := _tag_width(font, lower, px)
			if upper_width > upper_room or lower_width > lower_room:
				continue
			var balance := absf(upper_width / upper_room - lower_width / lower_room)
			if balance < best_balance:
				best_balance = balance
				chosen_upper = upper
				chosen_lower = lower
				chosen_size = px
		if chosen_size > 0:
			break
	if chosen_size == 0:
		return false
	var center_x := _face_size.x * 0.5
	var first_y := panel.position.y + 4.0 * s
	var upper_y := panel.position.y + 12.0 * s
	var lower_y := upper_y + maxf(9.0 * s, chosen_size * 1.11)
	var col: Color = lines[1][0][1]
	_text_segments(font, lines[0], Vector2(center_x, first_y), 10.0 * s, upper_room)
	_text_segments(font, [[chosen_upper, col]], Vector2(center_x, upper_y), chosen_size, upper_room)
	_text_segments(font, [[chosen_lower, col]], Vector2(center_x, lower_y), chosen_size, lower_room)
	return true


func _tag_width(font: Font, label: String, px: int) -> float:
	return font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, px)).x


## Name plate across the top of the art (right above the art window): as wide as it, name small at the left.
## The cost orb overlaps its right end (room is kept for it).
func _draw_top_name_plate(card_name: String, look: Dictionary) -> void:
	var s: float = look["s"]
	var art: Rect2 = look["art"]
	var plate := Rect2(art.position - Vector2(0, TOP_PLATE_HEIGHT * s), Vector2(art.size.x, (TOP_PLATE_HEIGHT - PLATE_GAP) * s))
	_draw_plate(plate, look)
	var corner_room := CHAMFERED_NAME_MARGIN * s if _chamfer_frame else 0.0 # the cut top-left corner takes some of the plate
	_plate_lettering(plate, card_name, 8.5 * s, COST_ORB_ROOM * s, s, look["styles"], corner_room)

## Type plate under the art window, as wide as it: the card type at the left, then a dash and its tribe + element ("Criatura — Humano · Gelo"),
## and for a spell its speed seal (small) at the right.
func _draw_bottom_type_plate(cd: Dictionary, look: Dictionary) -> void:
	var s: float = look["s"]
	var art: Rect2 = look["art"]
	var plate := Rect2(Vector2(art.position.x, art.end.y + PLATE_GAP * s), Vector2(art.size.x, BOTTOM_PLATE_HEIGHT * s))
	_draw_plate(plate, look)
	var label := String({"unit": "Criatura", "spell": "Feitiço", "artifact": "Artefato", "enchantment": "Encantamento", "provision": "Provisão"}.get(String(cd["type"]), ""))
	var details := CardDB.tribe_and_element_label(cd)
	if CardDB.is_equipment(cd):
		details = "Equipamento" if details == "" else "Equipamento · " + details
	elif CardDB.is_local(cd):
		details = "Local" if details == "" else "Local · " + details
	if details != "":
		label += " — " + details
	var is_spell: bool = cd["type"] == "spell"
	_plate_lettering(plate, label, 7.0 * s, (SPEED_BADGE_ROOM if is_spell else 0.0) * s, s, look["styles"])
	if is_spell:
		_speed_badge(Vector2(plate.end.x - 3.0 * s, plate.get_center().y), str(cd.get("speed", "lento")), s * SPEED_BADGE_SCALE, true)

const SPEED_BADGE_SCALE := 0.62 ## the speed seal on the type plate, relative to its normal size
const SPEED_BADGE_ROOM := 40.0 ## width at the type plate's right end kept free for the speed seal
const PLATE_INK_LIGHT := Color("#f6f0e0") ## plate lettering: light on every frame...
const PLATE_INK_DARK := Color("#131215") ## ...except the pearl Devoção one

## A plate shaded like a card-frame band: filled with the frame's own gradient at that spot of the card (split into
## bands for a multi-domain card), a light top and a dark bottom for volume, a thin black outline and slightly
## rounded corners.
func _draw_plate(plate: Rect2, look: Dictionary) -> void:
	var s: float = look["s"]
	var card_rect: Rect2 = look["r"]
	var styles: Array = look["styles"]
	var radius := 1.8 * s
	var outline_points := _plate_outline(plate, radius, look)
	if styles.size() < 2:
		var cols := PackedColorArray()
		for p in outline_points:
			cols.append(_frame_color_at(styles, card_rect, p.y))
		draw_polygon(outline_points, cols)
	else:
		_rrect_grad_split(card_rect, 0.0, styles, s, outline_points)
	var inner := plate.grow(-0.5 * s)
	var half := inner.size.y / 2.0
	_vgrad(Rect2(inner.position, Vector2(inner.size.x, half)), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.0))
	_vgrad(Rect2(inner.position + Vector2(0, half), Vector2(inner.size.x, half)), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.26))
	draw_polyline(outline_points + PackedVector2Array([outline_points[0]]), Color("#07060a"), 1.0 * s, true)

## Outline of a plate: a rounded rectangle, cut where it would stick out of a chamfered card (the artifact's
## top corners), keeping a margin inside the engraved line that runs along the frame.
func _plate_outline(plate: Rect2, radius: float, look: Dictionary) -> PackedVector2Array:
	var outline := _rrect_pts(plate, radius)
	if not _chamfer_frame:
		return outline
	var s: float = look["s"]
	var card_rect: Rect2 = look["r"]
	var rad: float = look["rad"]
	var inside := Geometry2D.offset_polygon(_rrect_pts(card_rect.grow(-5.0 * s), rad - 4.0 * s), -1.6 * s)
	var cut := Geometry2D.intersect_polygons(outline, inside[0])
	return outline if cut.is_empty() else cut[0]

## The frame's colour at height `y` of the card (domains averaged for a multi-domain card).
func _frame_color_at(styles: Array, card_rect: Rect2, y: float) -> Color:
	var k := clampf((y - card_rect.position.y) / card_rect.size.y, 0.0, 1.0)
	return _average_style_color(styles, "top").lerp(_average_style_color(styles, "bot"), k)

## Embossed lettering at the plate's left, shrunk to fit (`right_room` stays free at the right end):
## light with a dark edge on every frame, dark with a light edge on a frame that is only Devoção.
func _plate_lettering(plate: Rect2, text: String, max_size: float, right_room: float, s: float, styles: Array, extra_left_margin := 0.0) -> void:
	var font := UITheme.font("plate_name")
	var margin := 3.5 * s + extra_left_margin
	var font_size := _fit(font, text, max_size, plate.size.x - margin - right_room)
	var baseline := Vector2(plate.position.x + margin, plate.get_center().y + font_size * 0.3)
	var on_pearl_frame := true
	for style: Dictionary in styles:
		if style != STYLES["devocao"]:
			on_pearl_frame = false
	var ink := PLATE_INK_DARK if on_pearl_frame else PLATE_INK_LIGHT
	var edge := Color(1, 1, 1, 0.6) if on_pearl_frame else Color(0, 0, 0, 0.7)
	draw_string(font, _snap(baseline + Vector2(0, maxf(1.0, s * 0.5))), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(font_size), edge)
	draw_string(font, _snap(baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(font_size), ink)

## Border of a full-art champion: the essence gradient, kept bright all the way down (the normal frame fades to
## near-black at the bottom, which would read as a black border instead of the essence color).
func _bright_border_style(style: Dictionary) -> Dictionary:
	var top := Color(style["top"])
	return {"top": top, "bot": top.lerp(Color(style["bot"]), 0.4)}

## Shading that keeps the lettering readable over a full-card art: a light veil at the top (cost and
## essence gems), and a long smooth fade to dark from the middle of the card down, where the name,
## tribe and keyword tags are written.
func _draw_full_art_shading(art: Rect2, s: float) -> void:
	if battlefield_stats_only:
		return
	var shade := Color(0.02, 0.015, 0.03)
	s = _face_size.y / BASE.y
	_window_vgrad(Rect2(art.position, Vector2(art.size.x, 30 * s)), Color(shade, 0.5), Color(shade, 0))
	_window_vgrad(Rect2(Vector2(art.position.x, 62 * s), Vector2(art.size.x, 50 * s)), Color(shade, 0), Color(shade, 0.6))
	_window_vgrad(Rect2(Vector2(art.position.x, 112 * s), Vector2(art.size.x, art.end.y - 112 * s)), Color(shade, 0.6), Color(shade, 0.9))

## The name of a full-art champion: big Cinzel lettering with a drop shadow and a thick dark outline over
## the art, and a thin golden rule fading out on both sides underneath it.
func _draw_full_art_name(card_name: String, s: float, trim: Color) -> void:
	var name_font := UITheme.font("title_bold")
	var max_name_width := _face_size.x - 14 * s
	var font_size := _fit(name_font, card_name, 15.0 * s, max_name_width)
	if inst.get("compact_artifact", false) and _tag_width(name_font, card_name, int(font_size)) > max_name_width:
		var short_name := card_name
		while not short_name.is_empty() and _tag_width(name_font, short_name + "…", int(font_size)) > max_name_width:
			short_name = short_name.left(-1)
		card_name = short_name.strip_edges() + "…"
	var center_x := _face_size.x / 2
	_text(name_font, card_name, Vector2(center_x, _face_size.y * (117.0 / BASE.y) + 1.8 * s), font_size, Color(0, 0, 0, 0.6)) # drop shadow
	_text(name_font, card_name, Vector2(center_x, _face_size.y * (117.0 / BASE.y)), font_size, Color("#fff4dc"))
	var rule_y := _face_size.y * (122.0 / BASE.y)
	var half_length := 36.0 * s
	var thickness := 0.5 * s
	var rule_color := Color(trim.lightened(0.3), 0.9)
	var faded := Color(rule_color, 0.0)
	for direction in [-1.0, 1.0]:
		var outer_x: float = center_x + direction * half_length
		draw_polygon(PackedVector2Array([Vector2(outer_x, rule_y - thickness), Vector2(center_x, rule_y - thickness),
			Vector2(center_x, rule_y + thickness), Vector2(outer_x, rule_y + thickness)]), PackedColorArray([faded, rule_color, rule_color, faded]))
	_diamond(Vector2(center_x, rule_y), 2.2 * s, rule_color)

## Overlays shared by both faces: hit flash, dim veil. (The foil shine lives in card_glow.gdshader.)
func _finish(r: Rect2, rad: float, s: float) -> void:
	if inst.has("frozen"):
		_draw_frost_shell(r, rad, s)
	if proc_wave > 0 and proc_wave < 1:
		# a bright band of light sweeping across the card
		var bx := lerpf(-_face_size.y * 0.6, _face_size.x + 10 * s, proc_wave)
		var bw := 30 * s
		var sweep := PackedVector2Array([Vector2(bx - _face_size.y * 0.4, _face_size.y), Vector2(bx - _face_size.y * 0.4 + bw, _face_size.y), Vector2(bx + _face_size.y * 0.6 + bw, 0), Vector2(bx + _face_size.y * 0.6, 0)])
		for poly in Geometry2D.intersect_polygons(sweep, _body_outline(r, rad)):
			draw_colored_polygon(poly, Color(1, 0.93, 0.8, 0.32 * (1.0 - proc_wave * 0.6)))
	if proc > 0:
		draw_colored_polygon(_body_outline(r, rad), Color(proc_color.lightened(0.5), 0.22 * proc))
	if flash > 0:
		draw_colored_polygon(_body_outline(r, rad), Color(1, 0.2, 0.15, 0.45 * flash))
	if dim:
		draw_colored_polygon(_body_outline(r, rad), Color(0, 0, 0, 0.5))

## Fadiga (drawing from an empty deck) shown as if a card had been played: Obscura frame,
## a hooded skull with ember eyes and the damage spelled out.
func _draw_fatigue(r: Rect2, s: float, rad: float) -> void:
	var st: Dictionary = STYLES["trevas"]
	var trim := Color(st["trim"])
	if shadow:
		for i in 5:
			var g := r.grow((i * 2.2 + 1) * s)
			g.position.y += 4.0 * s
			_rrect_fill(g, rad + i * 2 * s, Color(0, 0, 0, 0.11))
	_rrect_grad(r, rad, Color(st["top"]), Color(st["bot"]))
	_rrect_line(r.grow(-0.5 * s), rad, Color("#07060a"), 1.6 * s)
	_rrect_line(r.grow(-2.6 * s), rad - 2 * s, Color(trim, 0.85), 1.1 * s)
	# art: a cowl in the dark, the skull peering out of it
	var art := Rect2(Vector2(7, 8) * s, Vector2(BASE.x - 14, 98) * s)
	draw_rect(art.grow(1.5 * s), Color("#07060a"))
	_vgrad(art, Color("#2a2338"), Color("#070609"))
	var c := art.get_center() + Vector2(0, 6 * s)
	for i in 6:
		draw_circle(c + Vector2(0, -4 * s), (44 - i * 6) * s, Color(0.55, 0.45, 0.75, 0.04))
	var hood := PackedVector2Array()
	for i in 21: # rounded top, flaring down to the bottom of the window
		var a := PI + i * PI / 20.0
		hood.append(c + Vector2(cos(a) * 30, -6 + sin(a) * 34) * s)
	hood.append(Vector2(c.x + 44 * s, art.end.y))
	hood.append(Vector2(c.x - 44 * s, art.end.y))
	draw_colored_polygon(hood, Color("#141119"))
	draw_polyline(hood, Color(0.6, 0.55, 0.75, 0.35), 1.2 * s, true)
	draw_circle(c + Vector2(0, -2 * s), 20 * s, Color("#030304"))
	var bone := Color("#bdb5a6")
	var k := c
	draw_circle(k + Vector2(0, -6 * s), 14 * s, bone)
	draw_rect(Rect2(k + Vector2(-8, 2) * s, Vector2(16, 11) * s), bone)
	for i in 3:
		var tx := k.x + (-4 + i * 4) * s
		draw_line(Vector2(tx, k.y + 8 * s), Vector2(tx, k.y + 13 * s), Color("#4a4540"), 1.0 * s)
	for sx in [-1.0, 1.0]:
		var eye := k + Vector2(sx * 6, -5) * s
		draw_circle(eye, 4.4 * s, Color("#050506"))
		draw_circle(eye, 2.6 * s, Color(1.0, 0.35, 0.15, 0.35))
		draw_circle(eye, 1.3 * s, Color("#ff7a3a"))
	draw_colored_polygon(PackedVector2Array([k + Vector2(0, 0), k + Vector2(-2, 4) * s, k + Vector2(2, 4) * s]), Color("#050506"))
	_vgrad(Rect2(art.position + Vector2(0, art.size.y - 22 * s), Vector2(art.size.x, 22 * s)), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55))
	draw_rect(art.grow(0.5 * s), Color(trim, 0.9), false, 1.2 * s)
	# name plate
	var py := 102.0 * s
	var ph := 20.0 * s
	var plate := PackedVector2Array([Vector2(3 * s, py + ph / 2), Vector2(10 * s, py), Vector2(_face_size.x - 10 * s, py),
		Vector2(_face_size.x - 3 * s, py + ph / 2), Vector2(_face_size.x - 10 * s, py + ph), Vector2(10 * s, py + ph)])
	draw_colored_polygon(plate, Color("#15121b"))
	draw_polyline(plate + PackedVector2Array([plate[0]]), trim, 1.2 * s, true)
	_text(UITheme.font("title_bold"), "Fadiga", Vector2(_face_size.x / 2, py + ph / 2 + 4.5 * s), 14 * s, Color("#fff4dc"))
	# rules text
	var panel := Rect2(Vector2(10, 126) * s, Vector2(BASE.x - 20, 36) * s)
	_rrect_fill(panel, 4 * s, Color(0, 0, 0, 0.38))
	_rrect_line(panel, 4 * s, Color(trim, 0.25), 1 * s)
	var bf := UITheme.font("bold")
	_text(bf, "Sem cartas!", Vector2(_face_size.x / 2, panel.position.y + 15 * s), 12 * s, Color("#e9dcc0"))
	var dmg := "Tome %d de dano." % fatigue
	_text(bf, dmg, Vector2(_face_size.x / 2, panel.position.y + 30 * s), _fit(bf, dmg, 12 * s, panel.size.x - 8 * s), Color("#ff8a80"))
	_diamond(Vector2(_face_size.x / 2, 2.5 * s), 3.5 * s, trim)
	_finish(r, rad, s)

## Frame styles in domain order: one per domain of the card (up to MAX_SHOWN_DOMAINS).
func _style_keys(cd: Dictionary) -> Array:
	if cd["rarity"] == "mythic":
		return ["mythic"]
	var out: Array = []
	for e in CardDB.essences_of(cd):
		if STYLES.has(e) and not out.has(e):
			out.append(e)
	return out.slice(0, MAX_SHOWN_DOMAINS) if not out.is_empty() else ["neutra"]

## The mean of one colour field ("trim", "glow") over the given frame styles.
func _average_style_color(styles: Array, field: String, fallback := "") -> Color:
	var mean := Color(styles[0][field] if fallback.is_empty() else styles[0].get(field, styles[0][fallback]))
	for index in range(1, styles.size()):
		var style: Dictionary = styles[index]
		var value = style[field] if fallback.is_empty() else style.get(field, style[fallback])
		mean = mean.lerp(Color(value), 1.0 / (index + 1))
	return mean

## A tower with a shut portcullis: Provocação's symbol on the keyword medallion.
func _taunt_gate_glyph(c: Vector2, g: float, tint: Color, alpha: float, s: float) -> void:
	draw_colored_polygon(_unit_pts(c, g, [[-0.55, 0.7], [-0.55, -0.7], [-0.33, -0.7], [-0.33, -0.45], [-0.11, -0.45],
		[-0.11, -0.7], [0.11, -0.7], [0.11, -0.45], [0.33, -0.45], [0.33, -0.7], [0.55, -0.7], [0.55, 0.7]]), Color(tint, alpha))
	var gate := PackedVector2Array()
	for i in 9:
		var a := PI + PI * i / 8.0
		gate.append(c + Vector2(cos(a) * 0.22, 0.2 + sin(a) * 0.25) * g)
	gate.append(c + Vector2(0.22, 0.7) * g)
	gate.append(c + Vector2(-0.22, 0.7) * g)
	draw_colored_polygon(gate, Color(0.03, 0.02, 0.04, minf(1.0, alpha * 6.0)))
	var bar_color := Color(tint, minf(1.0, alpha * 5.0))
	for bar_x in [-0.1, 0.1]:
		draw_line(c + Vector2(bar_x, -0.02) * g, c + Vector2(bar_x, 0.7) * g, bar_color, 0.8 * s, true)
	draw_line(c + Vector2(-0.22, 0.34) * g, c + Vector2(0.22, 0.34) * g, bar_color, 0.8 * s, true)

## The art of a frozen unit sealed in ice: a deep blue veil, rime on top, ice piling up at the bottom
## with crystals standing on it, and a big snowflake in the middle.
func _draw_frost(art: Rect2, s: float) -> void:
	var grow := frost_grow
	draw_colored_polygon(_art_window, Color(FROST_DEEP, 0.42 * grow))
	_window_vgrad(Rect2(art.position, Vector2(art.size.x, art.size.y * 0.4)), Color(1, 1, 1, 0.5 * grow), Color(1, 1, 1, 0))
	var pile_top := art.end.y - art.size.y * 0.45
	_window_vgrad(Rect2(Vector2(art.position.x, pile_top), Vector2(art.size.x, art.end.y - pile_top)), Color(0.85, 0.96, 1, 0), Color(0.85, 0.96, 1, 0.6 * grow))
	# crystals growing up from the bottom edge of the art (clipped to the art window)
	for crystal in FROST_CRYSTALS:
		var base := Vector2(art.position.x + art.size.x * crystal[0], art.end.y + 1 * s)
		var half_width: float = crystal[2] * s
		var tip := base + Vector2(0, -crystal[1] * s * grow)
		_window_polygon(PackedVector2Array([base + Vector2(-half_width, 0), tip, base + Vector2(half_width, 0)]), Color(0.7, 0.92, 1.0, 0.92 * grow))
		_window_polygon(PackedVector2Array([base, tip, base + Vector2(half_width, 0)]), Color(1, 1, 1, 0.85 * grow)) ## the lit facet
	_draw_snowflake(art.get_center(), art.size.x * 0.3 * (0.4 + 0.6 * grow), s, Color(1, 1, 1, 0.78 * grow))
	draw_polyline(_art_window + PackedVector2Array([_art_window[0]]), Color(1, 1, 1, 0.95 * grow), 2.2 * s, true)

## The art of a stunned unit: a dull amber veil (the circling stars are in card_glow.gdshader).
func _draw_stun(_art: Rect2, _s: float) -> void:
	draw_colored_polygon(_art_window, Color("#3a2a00", 0.34))

## A unit that just arrived and cannot attack yet (Enjoo de Invocação): the art dims to a calm
## slate-blue (the rising "z"s are in card_glow.gdshader).
func _draw_summoning_sickness(_art: Rect2, _s: float) -> void:
	draw_colored_polygon(_art_window, Color("#141b2e", 0.3))

## Ice over the whole card, drawn on top of everything: a cold tint, a white crust on the frame,
## icicles hanging from the top edge, twinkling glints, and the flash and shockwaves of the freezing moment.
func _draw_frost_shell(r: Rect2, rad: float, s: float) -> void:
	var grow := frost_grow
	_rrect_fill(r, rad, Color(0.45, 0.8, 1.0, 0.2 * grow))
	_rrect_line(r.grow(-1.0 * s), rad, Color(1, 1, 1, 0.95 * grow), 2.6 * s)
	_rrect_line(r.grow(-3.6 * s), maxf(rad - 2 * s, 0.0), Color(FROST_DEEP, 0.7 * grow), 1.6 * s)
	for icicle in FROST_ICICLES:
		var base := Vector2(_face_size.x * icicle[0], 1 * s)
		var half_width: float = icicle[2] * s
		var tip := base + Vector2(0, icicle[1] * s * grow)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-half_width, 0), tip, base + Vector2(half_width, 0)]), Color(0.72, 0.93, 1.0, 0.95 * grow))
		draw_colored_polygon(PackedVector2Array([base, tip, base + Vector2(-half_width, 0)]), Color(1, 1, 1, 0.9 * grow))
		draw_polyline(PackedVector2Array([base + Vector2(-half_width, 0), tip, base + Vector2(half_width, 0)]), Color(FROST_DEEP.darkened(0.2), 0.8 * grow), 0.8 * s, true)
	for glint_index in FROST_GLINTS.size():
		var twinkle := 0.4 + 0.6 * float(glint_index % 3) / 2.0
		if twinkle > 0.05:
			_draw_glint(FROST_GLINTS[glint_index] * _face_size, (3.0 + 6.0 * twinkle) * s, Color(1, 1, 1, twinkle * grow))
	if frost_burst > 0 and frost_burst < 1:
		var reach := 1.0 - pow(1.0 - frost_burst, 3.0)
		var fade := 1.0 - frost_burst
		_rrect_fill(r, rad, Color(0.85, 0.97, 1.0, 0.75 * fade * fade))
		_rrect_line(r.grow((4 + 44 * reach) * s), rad + 16 * reach * s, Color(1, 1, 1, 0.95 * pow(fade, 1.4)), (6.0 - 4.0 * reach) * s)
		var late_reach := 1.0 - pow(1.0 - clampf(frost_burst * 1.3 - 0.15, 0.0, 1.0), 3.0)
		_rrect_line(r.grow((4 + 30 * late_reach) * s), rad + 10 * late_reach * s, Color(FROST_DEEP, 0.8 * pow(fade, 1.4)), (5.0 - 3.0 * late_reach) * s)

## A six-armed snowflake with side branches.
func _draw_snowflake(c: Vector2, arm: float, s: float, col: Color) -> void:
	for i in 6:
		var direction := Vector2.from_angle(i * TAU / 6.0)
		draw_line(c, c + direction * arm, col, 2.0 * s, true)
		for branch_at in [0.55, 0.8]:
			var branch_base: Vector2 = c + direction * arm * branch_at
			for side in [-1.0, 1.0]:
				draw_line(branch_base, branch_base + direction.rotated(side * 0.9) * arm * 0.28, col, 1.5 * s, true)
	_diamond(c, arm * 0.14, Color(1, 1, 1, col.a))

## A four-pointed star of light.
func _draw_glint(c: Vector2, radius: float, col: Color) -> void:
	var inner := radius * 0.18
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -radius), c + Vector2(inner, -inner), c + Vector2(radius, 0), c + Vector2(inner, inner),
		c + Vector2(0, radius), c + Vector2(-inner, inner), c + Vector2(-radius, 0), c + Vector2(-inner, -inner)]), col)

## Fills a polygon, keeping only the part that falls inside the art window.
func _window_polygon(polygon: PackedVector2Array, col: Color) -> void:
	for piece in Geometry2D.intersect_polygons(polygon, _art_window):
		draw_colored_polygon(piece, col)

## Green/red when a live stat differs from its unmodified baseline.
static func stat_value_color(value: int, baseline: int) -> Color:
	return Color("#a8ffa0") if value > baseline else (Color("#ff8a80") if value < baseline else Color.WHITE)

## Armadura shown for a unit: the live total on the board (own + temporary + from adjacent allies,
## put in the view data by Main as "armor_total"), the printed value everywhere else.
static func armor_of_view(cd: Dictionary, instance: Dictionary) -> int:
	if instance.has("armor_total"):
		return int(instance["armor_total"])
	if instance.has("damage"):
		return Card.capped_armor(int(instance.get("armor", 0)) + int(instance.get("temp_armor", 0)) + int(instance.get("turn_armor", 0)), cd)
	return int(cd.get("armor", 0))

## The number after the keyword "Crítico" (1-4): the live level on the board (it can grow in play, and
## effects add temporary levels until end of turn), the printed one everywhere else. 0 = no Crítico, so no tag.
## On the board (the mirror always has "damage") a missing "rapidez" key means 0 (silenced or lost), not the printed value.
static func rapidez_of_view(cd: Dictionary, instance: Dictionary) -> int:
	var printed_level := 0 if instance.has("damage") else int(cd.get("rapidez", 0))
	var lent_or_printed := maxi(int(instance.get("rapidez", printed_level)), int(instance.get("rapidez_until_next_turn", 0)))
	return clampi(lent_or_printed + int(instance.get("temp_rapidez", 0)), 0, 3) # mirrors Card.rapidez_total

static func critico_of_view(cd: Dictionary, instance: Dictionary) -> int:
	var printed_level := 0 if instance.has("damage") else int(cd.get("critico", 0))
	var permanent_level := int(instance.get("critico", printed_level))
	return clampi(permanent_level + int(instance.get("temp_critico", 0)), 0, 4)

## The tag text of a Tóxico card: "Tóxico" (level 1), "Tóxico 2", or for the Ataque-based kind
## the live number on the board ("Tóxico 5") and "Tóxico X" everywhere else. Mirrors GameState.toxico_markers.
static func toxico_tag_of_view(cd: Dictionary, instance: Dictionary) -> String:
	var keyword_name: String = CardDB.keyword("toxico")["name"]
	if cd.get("toxico_equals_attack", false):
		if not instance.has("damage"):
			return keyword_name + " X"
		var live_attack: int = int(instance["atk"]) + int(instance.get("intrinsic_atk", 0)) + int(instance["temp_atk"]) + int(instance.get("temp_atk_until_next_turn", 0)) + int(instance.get("bonus_atk", 0)) + int(instance.get("fragments", 0))
		return "%s %d" % [keyword_name, maxi(1, live_attack)]
	var level := int(cd.get("toxico_level", 1))
	return keyword_name if level <= 1 else "%s %d" % [keyword_name, level]

## Attacks per turn this card can make: 2 with Ataque Duplo, which a card can also earn by reaching
## Crítico 4 ("critico_maximo": {"ataque_duplo": true}, Vael); otherwise 1. Mirrors GameState.attacks_allowed.
static func attacks_allowed_of_view(cd: Dictionary, instance: Dictionary) -> int:
	var keywords: Array = instance.get("keywords", cd.get("keywords", []))
	if keywords.has("ataque_duplo") or instance.get("aura_keywords", []).has("ataque_duplo"):
		return 2
	if critico_of_view(cd, instance) >= 4 and cd.get("critico_maximo", {}).get("ataque_duplo", false):
		return 2
	return 1

## Crítico X rolls a crit with X * 25% chance (level 4 = always).
static func critico_chance_percent(critico_level: int) -> int:
	return mini(100, critico_level * 25)

## Live keywords on the board, printed ones elsewhere.
func _keywords(cd: Dictionary) -> Array:
	if inst.has("damage"):
		var live_keywords: Array = inst.get("keywords", cd.get("keywords", [])).duplicate()
		for keyword_list_name in ["aura_keywords", "surge_keywords"]:
			for keyword in inst.get(keyword_list_name, []):
				if not live_keywords.has(keyword):
					live_keywords.append(keyword)
		if int(inst.get("repulsao_total", 1)) <= 0:
			live_keywords.erase("repulsao")
		return live_keywords
	var out: Array = cd.get("keywords", []).duplicate()
	for keyword in inst.get("permanent_buffs", {}).get("keywords", []):
		if not out.has(keyword):
			out.append(keyword)
	return out

## Printed or live level of Repulsão. The live board uses the same total as its aiming tax.
static func repulsao_of_view(cd: Dictionary, instance: Dictionary) -> int:
	if instance.has("repulsao_total"):
		return int(instance["repulsao_total"])
	var own_keywords: Array = instance.get("keywords", cd.get("keywords", [])) if instance.has("damage") else cd.get("keywords", [])
	var level := 0
	if own_keywords.has("repulsao"):
		level += maxi(1, int(cd.get("repulsao_level", 1)))
	for kw in own_keywords:
		if String(kw).begins_with("repulsao:"):
			level += maxi(1, int(String(kw).trim_prefix("repulsao:")))
	for keyword_list_name in ["aura_keywords", "surge_keywords"]:
		level += instance.get(keyword_list_name, []).count("repulsao")
	return level

static func repulsao_tag_of_view(cd: Dictionary, instance: Dictionary) -> String:
	return "Repulsão %d" % maxi(1, repulsao_of_view(cd, instance))


static func counter_badge_label(amount: int) -> String:
	return "+%d" % amount if amount > 0 else str(amount)


## Live periodic marker count. Queimadura uses the same dictionary but represents one flag.
static func dot_marker_count_of_view(instance: Dictionary, dot_id: String) -> int:
	if dot_id == "fragmento":
		return int(instance.get("fragments", 0)) # Fragmentos de Rai'Emofitir live on the card itself, not in dot_markers
	var markers: Dictionary = instance.get("dot_markers", {})
	var amount := int(markers.get(dot_id, 0))
	return (1 if amount > 0 else 0) if dot_id == "queimadura" else amount


## The inspection overlay can explain the next damage without numbering the status medallion.
static func burn_damage_of_view(instance: Dictionary) -> int:
	return maxi(0, int(instance.get("burn_damage", 0)))

## How many more turns of its controller a unit (or Leader) stays unable to heal; 0 = not blocked. The view
## data carries it already counted (main.gd derives it from the engine's heal_blocked_until and the game turn).
static func heal_block_turns_left_of_view(instance: Dictionary) -> int:
	return int(instance.get("heal_block_turns_left", 0))

## Turns of its controller left on a heal block that ends after game turn `blocked_until`, seen on turn `turn`.
## The block covers the rest of the current turn plus the controller's next turns, which come every second game
## turn and the last one is always `blocked_until`, so the count is those turns from now through that one
## (the current turn counts when it is the controller's own).
static func heal_block_turns_left(blocked_until: int, turn: int) -> int:
	if turn > blocked_until:
		return 0
	return (blocked_until - turn) / 2 + 1

## Shared live-marker palette. Keeping this here makes the exact same badge readable on cards and Leaders.
static func dot_badge_color(dot_id: String) -> Color:
	return {"silenciada": SILENCE_COL, "queimadura": BURN_COL, "veneno": POISON_COL, "sangramento": BLEED_COL, "atordoada": STUN_COL, "sem_cura": HEAL_BLOCK_COL, "congelar": FROST_DEEP, "fragmento": Color("#a63cff")}.get(dot_id, Color("#d8d2c4"))

## Draws every live status of a unit or Leader as a column of medallions hanging off `right_edge` (the
## edge of the card/plate), from `top` down to `bottom`. `amounts` is dot id -> amount.
## Up to MAX_STATUS_MEDALLIONS statuses each get their own medallion, bigger when there are fewer
## (`radius_by_count[n - 1]` is the radius for n medallions). With more statuses than that, the first
## ones keep fixed slots and the LAST slot takes turns showing the leftover ones: it pops each time it
## changes, and a segmented ring around it shows how many are taking turns and which one is up.
static func draw_status_column(target: CanvasItem, amounts: Dictionary, right_edge: float, top: float, bottom: float, radius_by_count: Array, scale: float, time: float, pulse := 0.5, text_scale := 1.0, show_fragment_caption := true, large_numerals := false) -> void:
	var active_ids: Array = []
	for dot_id in STATUS_ORDER:
		if int(amounts.get(dot_id, 0)) > 0:
			active_ids.append(dot_id)
	if active_ids.is_empty():
		return
	var slot_count := mini(active_ids.size(), MAX_STATUS_MEDALLIONS)
	var gap := 1.0 * scale
	# a medallion plus its drop shadow is 2.4 radii tall, so this is the largest radius where the stack fits
	var largest_radius_that_fits := ((bottom - top) / slot_count - gap) / 2.4
	var radius := minf(float(radius_by_count[slot_count - 1]), largest_radius_that_fits)
	var shadow_radius := radius * 1.2 # the medallion's drop shadow is its widest part
	var shares_last_slot := active_ids.size() > MAX_STATUS_MEDALLIONS
	var taking_turns: Array = active_ids.slice(MAX_STATUS_MEDALLIONS - 1) # statuses that share the last slot
	var turn_number := int(time / STATUS_TURN_SECONDS)
	var center := Vector2(right_edge - radius * 0.4, top + shadow_radius) # most of the medallion pokes out of the frame
	for slot in slot_count:
		var in_sharing_slot := shares_last_slot and slot == slot_count - 1
		var shown_id: String = taking_turns[turn_number % taking_turns.size()] if in_sharing_slot else active_ids[slot]
		var slot_radius := radius
		if in_sharing_slot:
			# the new status pops in: starts a bit small and settles to full size (ease-out)
			var settle := clampf(fposmod(time, STATUS_TURN_SECONDS) / 0.22, 0.0, 1.0)
			slot_radius = radius * (1.0 - 0.45 * pow(1.0 - settle, 3.0))
		draw_dot_badge(target, center, slot_radius, scale, shown_id, int(amounts[shown_id]), pulse, text_scale, show_fragment_caption, large_numerals)
		if in_sharing_slot:
			var current_index := turn_number % taking_turns.size()
			_draw_turn_ring(target, center, radius * 1.3, scale, taking_turns, current_index)
			_draw_hidden_count_pill(target, center + Vector2(radius * 0.8, radius * 0.95), radius, taking_turns.size() - 1, dot_badge_color(shown_id), text_scale)
		center.y += shadow_radius * 2.0 + gap

## The little "+N" capsule on the medallion that takes turns: N statuses are waiting behind the one on
## display. `anchor` is the capsule's center; it takes the on-display status's color.
static func _draw_hidden_count_pill(target: CanvasItem, anchor: Vector2, radius: float, hidden_count: int, accent: Color, text_scale: float) -> void:
	var font := UITheme.font("heavy")
	var label := "+%d" % hidden_count
	var font_size := maxi(6, int(radius * 0.85 * text_scale))
	var text_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pill_height := font_size * 1.05
	var pill_half_width := maxf(text_width / 2.0 + pill_height * 0.35, pill_height / 2.0) # never narrower than a circle
	var end_offset := Vector2(pill_half_width - pill_height / 2.0, 0.0) # centers of the two round ends
	for layer in 2:
		var layer_color := accent.lightened(0.25) if layer == 0 else Color("#150f1c")
		var grow := 1.0 if layer == 0 else 0.0 # the lighter layer is drawn first and larger, leaving a thin rim
		target.draw_circle(anchor - end_offset, pill_height / 2.0 + grow, layer_color)
		target.draw_circle(anchor + end_offset, pill_height / 2.0 + grow, layer_color)
		target.draw_rect(Rect2(anchor - end_offset - Vector2(0, pill_height / 2.0 + grow), Vector2(end_offset.x * 2.0, pill_height + grow * 2.0)), layer_color)
	target.draw_string(font, anchor + Vector2(-text_width / 2.0, font_size * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, accent.lightened(0.55))

## Segmented ring around the medallion that takes turns: one arc per status in the rotation, in that
## status's color; the arc of the one on display is bright and thick, the others are dim.
static func _draw_turn_ring(target: CanvasItem, center: Vector2, ring_radius: float, scale: float, status_ids: Array, current_index: int) -> void:
	var arc_span := TAU / status_ids.size()
	var gap_angle := 0.5 # radians left empty between two arcs
	for index in status_ids.size():
		var start_angle := -PI / 2.0 + index * arc_span + gap_angle / 2.0
		var is_current := index == current_index
		var arc_color := dot_badge_color(status_ids[index])
		if not is_current:
			arc_color = Color(arc_color, 0.35)
		target.draw_arc(center, ring_radius, start_angle, start_angle + arc_span - gap_angle, 12, arc_color, (2.2 if is_current else 1.4) * scale, true)

## Shared live-marker badge used by unit cards and LeaderView. The icon and count deliberately sit in
## the same medallion, so a marker never becomes invisible just because the target is a unit or Leader.
static func draw_dot_badge(target: CanvasItem, center: Vector2, radius: float, scale: float, dot_id: String, amount: int, pulse := 0.5, text_scale := 1.0, show_fragment_caption := true, large_numerals := false) -> void:
	if target == null or amount <= 0:
		return
	var col := dot_badge_color(dot_id)
	var deep: Color = {"silenciada": Color("#171728"), "veneno": Color("#241332"), "sangramento": Color("#5d1723"), "atordoada": Color("#4a3200"), "sem_cura": Color("#4a1024"), "fragmento": Color("#2a0a4a")}.get(dot_id, Color("#7d2114"))
	var danger := dot_id == "veneno" and amount >= 6
	var pulse_alpha := 0.6 + 0.4 * clampf(float(pulse), 0.0, 1.0)
	if dot_id == "fragmento" and show_fragment_caption:
		_draw_fragment_label(target, center, radius, scale, col, deep, pulse_alpha, text_scale)
	target.draw_circle(center + Vector2(0, 1.4 * scale), radius * 1.2, Color(0, 0, 0, 0.62))
	target.draw_circle(center, radius * 1.16, deep)
	target.draw_circle(center, radius * 1.08, Color("#ffb04d") if dot_id == "queimadura" else col)
	target.draw_circle(center, radius, col.darkened(0.58))
	var rim := Color("#ff8f86", pulse_alpha) if danger else Color(col.lightened(0.32), 0.9)
	target.draw_arc(center, radius * 1.07, 0, TAU, 28, rim, 1.4 * scale, true)

	var icon := PackedVector2Array()
	if dot_id == "silenciada":
		var wave := PackedVector2Array()
		for knot in [Vector2(-0.68, 0), Vector2(-0.42, 0), Vector2(-0.25, -0.34), Vector2(0.02, 0.42), Vector2(0.27, -0.25), Vector2(0.42, 0), Vector2(0.68, 0)]:
			wave.append(center + knot * radius)
		target.draw_polyline(wave, col.lightened(0.30), maxf(1.0, 1.25 * scale), true)
		var slash := Vector2(0.58, -0.58) * radius
		target.draw_line(center - slash, center + slash, deep, maxf(2.0, 3.2 * scale), true)
		target.draw_line(center - slash, center + slash, Color("#f0eefc"), maxf(1.2, 1.55 * scale), true)
		return
	if dot_id == "veneno":
		# the same smooth drop as Sangramento, in acid green with a dark purple rim
		_draw_drop(target, center, radius, scale, col.lightened(0.2), Color("#241332"))
	elif dot_id == "sangramento":
		_draw_drop(target, center, radius, scale, Color("#ff3348"), Color("#4a0a14"))
	elif dot_id == "atordoada":
		# five-point star, like the ones circling the stunned unit's head
		for point_index in 10:
			var point_angle := -PI / 2.0 + point_index * TAU / 10.0
			var point_radius := (0.82 if point_index % 2 == 0 else 0.36) * radius
			icon.append(center + Vector2(cos(point_angle), sin(point_angle)) * point_radius)
	elif dot_id == "congelar":
		# The live freeze badge shares the status column, not the burn icon.
		for ray in 6:
			var dir := Vector2.from_angle(ray * TAU / 6.0 - PI / 2.0)
			var tip := center + dir * radius * 0.78
			var branch := center + dir * radius * 0.48
			var edge := col.lightened(0.55)
			target.draw_line(center, tip, edge, 1.15 * scale, true)
			for side in [-1.0, 1.0]:
				var leaf := branch + (dir * 0.20 + dir.orthogonal() * 0.20 * float(side)) * radius
				target.draw_line(branch, leaf, edge, 1.0 * scale, true)
	elif dot_id == "sem_cura":
		_draw_blocked_cross(target, center, radius, scale, col)
	elif dot_id == "fragmento":
		# the purple X of Rai'Emofitir
		var reach := 0.62 * radius
		for corner in [Vector2(-1, -1), Vector2(1, -1)]:
			target.draw_line(center + corner * reach, center - corner * reach, Color("#2a0a4a"), 3.6 * scale, true)
			target.draw_line(center + corner * reach, center - corner * reach, col.lightened(0.25), 2.2 * scale, true)
	else:
		_draw_flame(target, center, radius, scale)
		if dot_id == "queimadura":
			return # Queimadura is a status, not a numbered stack.
	if not icon.is_empty(): # the drops draw themselves above
		target.draw_colored_polygon(icon, col.lightened(0.2))
		target.draw_polyline(icon + PackedVector2Array([icon[0]]), Color(1, 1, 1, 0.35), 0.65 * scale, true)
	var font := UITheme.font("heavy")
	var label := str(amount)
	if large_numerals:
		_draw_badge_number(target, center, radius, label, Color("#fff7ec"))
		return
	var font_size := maxi(1, int(radius * (1.12 if amount < 10 else 0.88) * text_scale))
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := center + Vector2(-width / 2.0, radius * 0.46)
	# Near-black digits with a pale halo: the icon behind them is light, so white text washed out.
	target.draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(2, int(radius * 0.28)), Color(col.lightened(0.7), 0.95))
	target.draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#120a18"))

## The "Fragmentos" capsule that runs from the Fragmentos medallion toward the middle of the card, so the
## badge reads "Fragmentos N" (the count is in the round medallion on top of the capsule's right end).
## It glows with the pulse in the Rai'Emofitir violet.
static func _draw_fragment_label(target: CanvasItem, center: Vector2, radius: float, scale: float, accent: Color, deep: Color, pulse_alpha: float, text_scale: float) -> void:
	var font := UITheme.font("heavy")
	var label := "Fragmentos"
	var font_size := maxi(6, int(radius * 0.72 * text_scale))
	var text_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var capsule_height := radius * 1.3
	var capsule_length := text_width + radius * 1.5
	var left_end := center - Vector2(capsule_length - capsule_height / 2.0, 0.0)
	var glow_color := Color(accent, 0.35 * pulse_alpha)
	for layer in 3:
		var layer_color := glow_color if layer == 0 else (accent.lightened(0.3) if layer == 1 else deep)
		var grow := (2.2 if layer == 0 else (1.0 if layer == 1 else 0.0)) * scale
		target.draw_circle(left_end, capsule_height / 2.0 + grow, layer_color)
		target.draw_rect(Rect2(left_end - Vector2(0, capsule_height / 2.0 + grow), Vector2(center.x - left_end.x, capsule_height + grow * 2.0)), layer_color)
	target.draw_string(font, Vector2(center.x - radius * 1.2 - text_width, center.y + font_size * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, accent.lightened(0.6))

## The icon of Sangramento (blood) and Veneno (poison): a smooth drop. Its round body is a true circle and
## its two sides are the straight lines that touch that circle and meet at the tip, so the outline has no
## corners or dents. A dark rim and a soft white shine on the upper left make it read as a liquid drop.
static func _draw_drop(target: CanvasItem, center: Vector2, radius: float, scale: float, fill_color: Color, rim_color: Color) -> void:
	var tip := center + Vector2(0, -0.82 * radius)
	var body_center := center + Vector2(0, 0.2 * radius)
	var body_radius := 0.46 * radius
	# angle between "straight up" and the point where each side touches the round body
	var side_angle := acos(body_radius / tip.distance_to(body_center))
	var first_angle := -PI / 2.0 + side_angle # right side, then down around the bottom to the left side
	var last_angle := 3.0 * PI / 2.0 - side_angle
	var arc_steps := 40
	var outline := PackedVector2Array([tip])
	for step in arc_steps + 1:
		var angle := lerpf(first_angle, last_angle, float(step) / arc_steps)
		outline.append(body_center + Vector2(cos(angle), sin(angle)) * body_radius)
	target.draw_colored_polygon(outline, fill_color)
	target.draw_polyline(outline + PackedVector2Array([tip]), rim_color, 1.0 * scale, true)
	# glossy shine: a short curved stroke inside the upper left of the body
	target.draw_arc(body_center, body_radius * 0.62, PI * 1.05, PI * 1.42, 12, Color(1, 1, 1, 0.75), 1.3 * scale, true)

## Sem cura's icon: the classic heal cross with a "no entry" slash across it, so it reads as "healing is off".
static func _draw_blocked_cross(target: CanvasItem, center: Vector2, radius: float, scale: float, cross_color: Color) -> void:
	var arm := 0.24 * radius # half the thickness of each bar
	var reach := 0.74 * radius # half the length of each bar
	var cross := PackedVector2Array([
		center + Vector2(-arm, -reach), center + Vector2(arm, -reach), center + Vector2(arm, -arm),
		center + Vector2(reach, -arm), center + Vector2(reach, arm), center + Vector2(arm, arm),
		center + Vector2(arm, reach), center + Vector2(-arm, reach), center + Vector2(-arm, arm),
		center + Vector2(-reach, arm), center + Vector2(-reach, -arm), center + Vector2(-arm, -arm),
	])
	target.draw_colored_polygon(cross, cross_color.lightened(0.2))
	target.draw_polyline(cross + PackedVector2Array([cross[0]]), Color(1, 1, 1, 0.35), 0.65 * scale, true)
	# the slash: a dark border first so the bright line stays readable over the cross
	var slash_from := center + Vector2(-0.8, 0.8) * radius
	var slash_to := center + Vector2(0.8, -0.8) * radius
	target.draw_line(slash_from, slash_to, Color("#2a0610"), 2.6 * scale, true)
	target.draw_line(slash_from, slash_to, Color("#ff3b4e"), 1.5 * scale, true)

## Queimadura's icon: a real fire flame, like the 🔥 emoji. The outline is made of smooth curves: a tall
## main tongue leaning a little to the right, a smaller tongue on each side and a round bottom. Inside it
## sit a smaller orange flame and a yellow core, so it glows hotter toward the base.
static func _draw_flame(target: CanvasItem, center: Vector2, radius: float, scale: float) -> void:
	# Each curve is [start, control 1, control 2, end], in radius units around the center (y grows downward).
	var outer_curves := [
		[Vector2(0.06, -0.92), Vector2(0.22, -0.7), Vector2(0.3, -0.46), Vector2(0.24, -0.28)], # main tongue, right edge
		[Vector2(0.24, -0.28), Vector2(0.34, -0.34), Vector2(0.46, -0.42), Vector2(0.5, -0.56)], # up to the right tongue
		[Vector2(0.5, -0.56), Vector2(0.7, -0.22), Vector2(0.5, 0.76), Vector2(0.0, 0.76)], # right side down to the bottom
		[Vector2(0.0, 0.76), Vector2(-0.48, 0.76), Vector2(-0.7, 0.0), Vector2(-0.5, -0.4)], # bottom up to the left tongue
		[Vector2(-0.5, -0.4), Vector2(-0.42, -0.3), Vector2(-0.3, -0.22), Vector2(-0.2, -0.22)], # down into the left notch
		[Vector2(-0.2, -0.22), Vector2(-0.22, -0.52), Vector2(-0.08, -0.7), Vector2(0.06, -0.92)], # main tongue, left edge
	]
	var core_curves := [
		[Vector2(0.02, -0.2), Vector2(0.16, 0.04), Vector2(0.34, 0.64), Vector2(0.0, 0.64)],
		[Vector2(0.0, 0.64), Vector2(-0.34, 0.64), Vector2(-0.16, 0.04), Vector2(0.02, -0.2)],
	]
	var outer := _curves_to_polygon(outer_curves, center, radius)
	# the middle layer is the same flame, shrunk toward a point near its bottom
	var middle_anchor := center + Vector2(0, 0.62 * radius)
	var middle := PackedVector2Array()
	for point in outer:
		middle.append(middle_anchor + (point - middle_anchor) * 0.7)
	var core := _curves_to_polygon(core_curves, center, radius)
	target.draw_colored_polygon(outer, Color("#ff4a1c"))
	target.draw_colored_polygon(middle, Color("#ff8f1f"))
	target.draw_colored_polygon(core, Color("#ffd94a"))
	target.draw_polyline(outer + PackedVector2Array([outer[0]]), Color("#4a0c04"), 0.9 * scale, true)

## Turns a chain of cubic Bézier curves (each [start, control 1, control 2, end], in radius units) into
## one closed polygon around `center`.
static func _curves_to_polygon(curves: Array, center: Vector2, radius: float) -> PackedVector2Array:
	var steps_per_curve := 10
	var polygon := PackedVector2Array()
	for curve in curves:
		for step in steps_per_curve: # the last point of each curve is the first of the next, so it is skipped
			var t := float(step) / steps_per_curve
			var point: Vector2 = curve[0].bezier_interpolate(curve[1], curve[2], curve[3], t)
			polygon.append(center + point * radius)
	return polygon

## Everything that gets a status medallion on this card, status id -> amount: the live periodic
## markers (Queimadura/Veneno/Sangramento) and the stun markers (Atordoada).
func _status_amounts() -> Dictionary:
	var amounts := {}
	for status_id in STATUS_ORDER:
		var amount := dot_marker_count_of_view(inst, status_id)
		if status_id == "silenciada":
			amount = 1 if not silence_badge_hidden and inst.get("over", {}).get("silenced", false) else 0
		elif status_id == "atordoada":
			amount = int(inst.get("stunned", 0))
		elif status_id == "congelar":
			amount = int(inst.get("frozen", amount))
		elif status_id == "sem_cura":
			amount = heal_block_turns_left_of_view(inst)
		if amount > 0:
			amounts[status_id] = amount
	return amounts

## Draw the status medallions as a column hanging off the right edge of the card, like a display
## attached to the frame rather than printed on the art. They stack instead of replacing one another,
## so simultaneous statuses stay unambiguous (see draw_status_column for what happens past 3).
func _draw_dot_badges(art: Rect2, s: float, pulse: float) -> void:
	var column_top := art.position.y + 22 * s # just below the essence/doom corner (it ends ~22 px into the art)
	var column_bottom := art.end.y # the name plate starts right under the art
	var radius_by_count := [10 * s * DOT_BADGE_ENLARGEMENT, 10 * s * 1.35, 10 * s]
	if battlefield_stats_only:
		radius_by_count = [22.0 * s, 18.0 * s, 14.0 * s]
	var amounts := _status_amounts()
	_status_overflow = amounts.size() > MAX_STATUS_MEDALLIONS
	draw_status_column(self, amounts, _face_size.x, column_top, column_bottom, radius_by_count, s, _t, pulse, 1.0, not battlefield_stats_only, battlefield_stats_only)

const SIDE_BADGE_SHRINK := 0.9 ## keyword medallion size when a card shows 3 or more
const SIDE_BADGE_SPACING := 23.0 ## distance between medallions of the column, at full size
const SIDE_BADGE_FIRST_Y := 22.0 ## first medallion's center below the art window top, like the status column on the right
const SIDE_BADGE_FIRST_Y_FULL_ART := 40.0 ## lower on full-art cards to keep the top corner clear
const SIDE_BADGE_OVERHANG := 0.4 ## how much of the medallion's radius sits inside the frame; the rest pokes out of the left edge

## Round medallions in a column hanging off the left edge of the card, outside the art: the mirror
## of the status column on the right. With 3 or more they shrink a little, and the column
## tightens to stay above the name plate.
func _kw_badges(art: Rect2, cd: Dictionary, s: float, full_art: bool) -> void:
	var kws := _keywords(cd)
	var rapidez_level := rapidez_of_view(cd, inst)
	var in_field := battlefield_stats_only and inst.has("damage")
	var shown_keywords: Array = BADGES.keys().filter(func(kw: String) -> bool:
		if kw == "rapidez":
			return (in_field or show_rapidez_badge_in_overlay) and rapidez_level > 0
		if kw == "rompante" and not in_field:
			return false
		return kws.has(kw))
	var armor_value := armor_of_view(cd, inst)
	var shows_use_badge: bool = inst.has("damage") and cd.get("activated", {}).get("exhaust", false)
	var constants_nullified: bool = inst.get("over", {}).get("constants_nullified", false)
	var counter_total := int(inst.get("counters", 0)) if inst.has("damage") else 0
	var prepared := inst.has("prepared_turn")
	var total := shown_keywords.size() + (1 if armor_value > 0 else 0) + (1 if shows_use_badge else 0) + (1 if constants_nullified else 0) + (1 if counter_total != 0 else 0) + (1 if prepared else 0)
	var shrink := SIDE_BADGE_SHRINK if total >= 3 else 1.0
	var radius := _side_badge_radius(art, total, s, shrink, full_art)
	var badge_index := 0
	var c := Vector2.ZERO
	for kw in shown_keywords:
		c = _side_badge_position(art, badge_index, total, s, shrink, full_art)
		var amount := maxi(1, repulsao_of_view(cd, inst)) if kw == "repulsao" else 0
		if kw == "rapidez" and int(inst.get("frozen", 0)) == 0 and int(inst.get("stunned", 0)) == 0:
			amount = rapidez_level
		_kw_badge(kw, c, radius, s, amount)
		badge_index += 1
	if armor_value > 0:
		c = _side_badge_position(art, badge_index, total, s, shrink, full_art)
		_armor_badge(c, radius, s, armor_value)
		badge_index += 1
	# an Ao Ativar that exhausts the unit: lit while it can still be used, dark once spent.
	# Shown on both turns, since the dim veil only means "can't attack" on the owner's turn.
	if shows_use_badge:
		c = _side_badge_position(art, badge_index, total, s, shrink, full_art)
		_use_badge(c, radius, s, not inst.get("exhausted", false))
		badge_index += 1
	if counter_total != 0:
		c = _side_badge_position(art, badge_index, total, s, shrink, full_art)
		_counters_badge(c, radius, s, counter_total)
		badge_index += 1
	# a unit whose Constante effects were wiped (Operador Abinésio Ferreira): a red X
	if constants_nullified:
		c = _side_badge_position(art, badge_index, total, s, shrink, full_art)
		_constants_nullified_badge(c, radius, s)
		badge_index += 1
	if prepared:
		c = _side_badge_position(art, badge_index, total, s, shrink, full_art)
		_prepared_badge(c, radius, s)

## Preparar medallion (ported from the Magic playtester's Plot): a violet disc with a "P" on a card waiting in exile.
func _prepared_badge(c: Vector2, r: float, s: float) -> void:
	var violet := Color("#c07bff")
	draw_circle(c + Vector2(0, 1.4 * s), r * 1.18, Color(0, 0, 0, 0.55))
	draw_circle(c, r * 1.14, UITheme.GOLD_DARK.darkened(0.3))
	draw_circle(c, r * 1.07, violet.darkened(0.15))
	draw_circle(c, r, violet.darkened(0.78))
	draw_arc(c, r * 1.07, 0, TAU, 24, Color(violet.lightened(0.4), 0.8), 0.8 * s, true)
	if not battlefield_stats_only:
		_text(UITheme.font("heavy"), "P", c + Vector2(0, r * 0.32), r, Color("#f0e0ff"))

## Medalhão de marcadores +1/+1 (portado do playtester de Magic): disco verde com "+N", N = quantos marcadores a criatura tem agora.
## Só primitivas, desenhado ao vivo enquanto a criatura tiver ao menos um marcador.
func _counters_badge(c: Vector2, r: float, s: float, amount: int) -> void:
	var green := Color("#7be08a") if amount > 0 else Color("#e07b7b") # negativo = marcadores -1/-1
	draw_circle(c + Vector2(0, 1.4 * s), r * 1.18, Color(0, 0, 0, 0.55))
	draw_circle(c, r * 1.14, UITheme.GOLD_DARK.darkened(0.3))
	draw_circle(c, r * 1.07, green.darkened(0.15))
	draw_circle(c, r, green.darkened(0.78))
	draw_circle(c - Vector2(0, r * 0.35), r * 0.62, Color(green, 0.16))
	draw_arc(c, r * 1.07, 0, TAU, 24, Color(green.lightened(0.4), 0.8), 0.8 * s, true)
	var label := counter_badge_label(amount)
	if battlefield_stats_only:
		_draw_badge_number(self, c, r, label, Color("#fff4f4") if amount < 0 else Color("#e5ffe8"))
		return
	var size := r * (1.0 if absi(amount) < 10 else 0.78)
	_text(UITheme.font("heavy"), label, c + Vector2(0, size * 0.32), size, Color("#d8ffd8"))

## A full-art card keeps its domain seal in the top-left corner, so its column starts lower. The spacing
## closes up when the column would run past the bottom of the art.
func _side_badge_position(art: Rect2, index: int, total: int, s: float, shrink: float, full_art: bool) -> Vector2:
	var first_y := (SIDE_BADGE_FIRST_Y_FULL_ART if full_art else SIDE_BADGE_FIRST_Y) * s
	var radius := _side_badge_radius(art, total, s, shrink, full_art)
	var spacing := SIDE_BADGE_SPACING * shrink * s
	if battlefield_stats_only:
		spacing = radius * 2.38
	if total > 1:
		spacing = minf(spacing, (art.size.y - first_y - radius * (1.22 if battlefield_stats_only else 1.0)) / (total - 1))
	var inset := 0.74 if battlefield_stats_only else SIDE_BADGE_OVERHANG
	return Vector2(radius * inset, art.position.y + first_y + spacing * index)

func _side_badge_radius(art: Rect2, total: int, s: float, shrink: float, full_art: bool) -> float:
	if not battlefield_stats_only:
		return 10.0 * s * shrink
	var first_y := (SIDE_BADGE_FIRST_Y_FULL_ART if full_art else SIDE_BADGE_FIRST_Y) * s
	var radius_that_fits := (art.size.y - first_y) / (1.22 + 2.38 * maxi(0, total - 1))
	return minf((15.0 if total < 3 else 14.2) * s, radius_that_fits)

## Shared high-contrast numerals for badges on the compact battlefield face, not the inspect overlay.
static func _draw_badge_number(target: CanvasItem, center: Vector2, radius: float, label: String, ink: Color) -> void:
	var font := UITheme.font("heavy")
	var px := maxi(1, roundi(radius * 1.50))
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > radius * 1.72:
		px = maxi(1, floori(px * radius * 1.72 / w))
		w = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pos := (center + Vector2(-w * 0.5, (font.get_ascent(px) - font.get_descent(px)) * 0.5)).round()
	target.draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(2, roundi(radius * 0.24)), Color("#100a15"))
	target.draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)

## Armadura medallion: a steel shield with the amount written on it.
func _armor_badge(c: Vector2, r: float, s: float, amount: int) -> void:
	var steel := Color("#b8c4d2")
	draw_circle(c + Vector2(0, 1.4 * s), r * 1.18, Color(0, 0, 0, 0.5))
	draw_circle(c, r * 1.14, UITheme.GOLD_DARK.darkened(0.3))
	draw_circle(c, r * 1.07, UITheme.GOLD)
	draw_circle(c, r, steel.darkened(0.82))
	draw_arc(c, r * 1.07, 0, TAU, 24, Color(UITheme.GOLD_LIGHT, 0.7), 0.8 * s, true)
	draw_colored_polygon(_shape("shield", c, r * 0.82), steel.darkened(0.15))
	draw_colored_polygon(_shape("shield", c, r * 0.64), steel.darkened(0.55))
	if battlefield_stats_only:
		_draw_badge_number(self, c, r, str(amount), Color.WHITE)
	else:
		_text(UITheme.font("heavy"), str(amount), c + Vector2(0, r * 0.32), r * 1.05, Color.WHITE)

## Durabilidade icon: a worn brass shield, no medallion around it, with a crack across it and the points left
## written on it, like the stat gem of a unit (artifacts have no stats, so it takes their corner).
## The number turns red on the last point, the warning that the next use breaks the artifact; an artifact that
## nothing wears down (pure-stat equipment, its Durability is only decorative) never warns.
func _durability_icon(c: Vector2, r: float, s: float, points_left: int, can_wear_out := true) -> void:
	var brass := DURABILITY_COL
	var outline := _shape("shield", c, r)
	var shadow := _grow(outline, c, 1.18)
	for i in shadow.size():
		shadow[i] += Vector2(0, 2 * s)
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
	draw_colored_polygon(_grow(outline, c, 1.16), UITheme.GOLD_DARK.darkened(0.3))
	draw_colored_polygon(_grow(outline, c, 1.1), UITheme.GOLD)
	draw_colored_polygon(outline, brass.darkened(0.55))
	draw_colored_polygon(_grow(outline, c - Vector2(0, r * 0.1), 0.86), brass.darkened(0.2))
	var rim := _grow(outline, c, 1.1)
	draw_polyline(rim + PackedVector2Array([rim[0]]), Color(UITheme.GOLD_LIGHT, 0.7), 0.9 * s, true)
	# the crack: a jagged line from the top edge down to the lower right, dark so it reads as a fissure in the metal
	var crack := _unit_pts(c, r, [[0.12, -0.9], [-0.1, -0.5], [0.16, -0.2], [-0.04, 0.12], [0.2, 0.42], [0.08, 0.7]])
	draw_polyline(crack, Color("#120d06"), 1.9 * s, true)
	draw_polyline(crack, Color(brass.lightened(0.35), 0.75), 0.7 * s, true)
	if battlefield_stats_only and not can_wear_out:
		return
	var number_color := Color("#ff7a6b") if can_wear_out and points_left <= 1 else Color.WHITE
	var font := UITheme.font("heavy")
	var font_size := int(r * 1.3)
	var text := str(points_left)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var position := Vector2(c.x - width / 2, c.y + font_size * 0.34 - r * 0.1)
	draw_string_outline(font, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, max(3, int(font_size / 4.0)), Color(0, 0, 0, 0.9))
	draw_string(font, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, number_color)

## Live Condenada marker: a dark medallion with a violet skull (cranium, jaw, eye sockets, nose).
func _doom_badge(c: Vector2, r: float, s: float) -> void:
	draw_circle(c + Vector2(0, 1.4 * s), r * 1.2, Color(0, 0, 0, 0.62))
	draw_circle(c, r * 1.16, Color("#2a0a4a"))
	draw_circle(c, r * 1.08, DOOM_COL)
	draw_circle(c, r, Color("#160726"))
	var bone := Color("#eadcff")
	draw_circle(c + Vector2(0, -r * 0.14), r * 0.52, bone) # cranium
	draw_rect(Rect2(c + Vector2(-r * 0.27, r * 0.2), Vector2(r * 0.54, r * 0.4)), bone) # jaw
	var socket := Color("#160726")
	draw_circle(c + Vector2(-r * 0.2, -r * 0.1), r * 0.15, socket) # eye sockets
	draw_circle(c + Vector2(r * 0.2, -r * 0.1), r * 0.15, socket)
	draw_colored_polygon(_unit_pts(c, r, [[0.0, 0.04], [-0.08, 0.24], [0.08, 0.24]]), socket) # nose
	for i in 2: # teeth gaps
		draw_line(c + Vector2((-0.09 + i * 0.18) * r, 0.42 * r), c + Vector2((-0.09 + i * 0.18) * r, 0.6 * r), socket, 0.9 * s)

func _use_badge(c: Vector2, r: float, s: float, ready: bool) -> void:
	var col := TRIGGER_COL if ready else Color("#6f6a78")
	draw_circle(c + Vector2(0, 1.4 * s), r * 1.18, Color(0, 0, 0, 0.5))
	draw_circle(c, r * 1.14, UITheme.GOLD_DARK.darkened(0.3 if ready else 0.6))
	draw_circle(c, r * 1.07, UITheme.GOLD if ready else UITheme.GOLD_DARK)
	draw_circle(c, r, col.darkened(0.82))
	if ready:
		draw_circle(c - Vector2(0, r * 0.35), r * 0.62, Color(col, 0.18))
	var bolt := _unit_pts(c, r * 0.8, [[0.2, -0.85], [-0.5, 0.1], [-0.05, 0.1], [-0.22, 0.85], [0.5, -0.15], [0.05, -0.15]])
	draw_colored_polygon(bolt, col.lightened(0.15) if ready else Color(col, 0.55))
	if not ready:
		draw_line(c + Vector2(-0.7, 0.7) * r, c + Vector2(0.7, -0.7) * r, Color("#1a171f"), 1.6 * s, true)

## Constante anulada medallion: a dark disc with a thick red X.
func _constants_nullified_badge(c: Vector2, r: float, s: float) -> void:
	var red := Color("#e03a3a")
	draw_circle(c + Vector2(0, 1.4 * s), r * 1.18, Color(0, 0, 0, 0.5))
	draw_circle(c, r * 1.14, UITheme.GOLD_DARK.darkened(0.3))
	draw_circle(c, r * 1.07, UITheme.GOLD)
	draw_circle(c, r, red.darkened(0.85))
	draw_arc(c, r * 1.07, 0, TAU, 24, Color(UITheme.GOLD_LIGHT, 0.7), 0.8 * s, true)
	var reach := r * 0.58
	draw_line(c + Vector2(-reach, -reach), c + Vector2(reach, reach), Color("#1a0606"), 3.6 * s, true)
	draw_line(c + Vector2(-reach, reach), c + Vector2(reach, -reach), Color("#1a0606"), 3.6 * s, true)
	draw_line(c + Vector2(-reach, -reach), c + Vector2(reach, reach), red, 2.4 * s, true)
	draw_line(c + Vector2(-reach, reach), c + Vector2(reach, -reach), red, 2.4 * s, true)

func _kw_badge(kw: String, c: Vector2, r: float, s: float, amount: int = 0) -> void:
	var col: Color = BADGES[kw]
	# bezel and body, same metal as the gems
	draw_circle(c + Vector2(0, 1.4 * s), r * 1.18, Color(0, 0, 0, 0.5))
	draw_circle(c, r * 1.14, UITheme.GOLD_DARK.darkened(0.3))
	draw_circle(c, r * 1.07, UITheme.GOLD)
	draw_circle(c, r, col.darkened(0.82))
	draw_circle(c - Vector2(0, r * 0.35), r * 0.62, Color(col, 0.1))
	draw_arc(c, r * 1.07, 0, TAU, 24, Color(UITheme.GOLD_LIGHT, 0.7), 0.8 * s, true)
	var g := r * 0.8 # glyph radius
	var lit := col.lightened(0.15)
	match kw:
		"rompante": # a horizontal arrow clears an open bronze gate
			var gate := c + Vector2(-0.28, 0) * g
			draw_arc(gate, g * 0.63, PI * 0.50, PI * 1.50, 16, lit, 1.25 * s, true)
			draw_line(gate + Vector2(0, -0.63) * g, gate + Vector2(0.35, -0.63) * g, lit, 1.25 * s, true)
			draw_line(gate + Vector2(0, 0.63) * g, gate + Vector2(0.35, 0.63) * g, lit, 1.25 * s, true)
			var arrow := _unit_pts(c, g, [[-0.52, -0.12], [0.33, -0.12], [0.33, -0.40], [0.93, 0], [0.33, 0.40], [0.33, 0.12], [-0.52, 0.12]])
			draw_colored_polygon(arrow, Color("#fff4dd"))
		"rapidez":
			_draw_rapidez_runner(c, r, s, lit, amount)
		"pacifista":
			draw_line(c + Vector2(-0.42, -0.78) * g, c + Vector2(-0.42, 0.82) * g, Color("#e8e9df"), 1.8 * s, true)
			var flag := _unit_pts(c, g, [[-0.38, -0.72], [-0.06, -0.80], [0.28, -0.65], [0.68, -0.72], [0.68, -0.04], [0.28, 0.04], [-0.06, -0.10], [-0.38, -0.02]])
			draw_colored_polygon(flag, Color("#fffef5"))
			draw_polyline(_unit_pts(c, g, [[-0.05, -0.67], [0.28, -0.53], [0.60, -0.59]]), Color("#c9d5d4"), 0.7 * s, true)
		"provocacao": # a tower with a shut portcullis: the way is barred
			_taunt_gate_glyph(c + Vector2(0, 0.05 * g), g * 1.08, lit, 1.0, s)
		"voo": # a wing, feathers trailing down-left
			var wing := _unit_pts(c, g, [[-0.66, 0.52], [-0.62, 0.05], [-0.42, -0.32], [-0.06, -0.58], [0.38, -0.72],
				[0.74, -0.7], [0.44, -0.42], [0.66, -0.36], [0.32, -0.1], [0.52, -0.02], [0.16, 0.18], [0.34, 0.28],
				[-0.04, 0.42], [-0.32, 0.52]])
			draw_colored_polygon(wing, lit)
			draw_polyline(_unit_pts(c, g, [[-0.48, 0.34], [-0.3, -0.1], [0.05, -0.38], [0.5, -0.56]]), Color(col.darkened(0.6), 0.8), 0.8 * s, true)
		"longo_alcance": # an arrow in flight
			var tail := c + Vector2(-0.62, 0.62) * g
			draw_line(tail, c + Vector2(0.36, -0.36) * g, lit, 1.3 * s, true)
			draw_colored_polygon(_unit_pts(c, g, [[0.74, -0.74], [0.52, -0.16], [0.16, -0.52]]), lit)
			for k in [0.0, 0.2]:
				var b := tail + Vector2(k, -k) * g
				draw_line(b, b + Vector2(-0.3, -0.06) * g, lit, 1.1 * s, true)
				draw_line(b, b + Vector2(0.06, 0.3) * g, lit, 1.1 * s, true)
		"vigilancia": # an open eye
			var eye := PackedVector2Array()
			for i in 13:
				eye.append(c + Vector2(-0.8 + 1.6 * i / 12.0, -0.5 * sin(PI * i / 12.0)) * g)
			for i in range(11, 0, -1):
				eye.append(c + Vector2(-0.8 + 1.6 * i / 12.0, 0.5 * sin(PI * i / 12.0)) * g)
			draw_colored_polygon(eye, lit)
			draw_circle(c, 0.34 * g, col.darkened(0.82))
			draw_circle(c, 0.16 * g, lit)
		"furtividade": # a hood with two eyes glinting in the dark
			draw_colored_polygon(_unit_pts(c, g, [[0, -0.86], [0.44, -0.5], [0.64, 0.05], [0.66, 0.72], [-0.66, 0.72],
				[-0.64, 0.05], [-0.44, -0.5]]), lit)
			var face := PackedVector2Array()
			for i in 20:
				var a := i * TAU / 20
				face.append(c + Vector2(cos(a) * 0.36, 0.18 + sin(a) * 0.42) * g)
			draw_colored_polygon(face, col.darkened(0.85))
			for x in [-0.15, 0.15]:
				draw_circle(c + Vector2(x, 0.12) * g, 0.075 * g + 0.3 * s, Color.WHITE)
		"intimidacao": # a glaring pair of eyes under angry brows
			for sx in [-1.0, 1.0]:
				draw_colored_polygon(_unit_pts(c, g, [[sx * 0.88, -0.38], [sx * 0.08, 0.02], [sx * 0.2, 0.46], [sx * 0.8, 0.3]]), lit)
				draw_circle(c + Vector2(sx * 0.36, 0.2) * g, 0.1 * g + 0.3 * s, col.darkened(0.85))
		"obsessao": # a crown inside a target: it only hunts the enemy Leader
			draw_arc(c, g * 0.86, 0, TAU, 28, col, 1.3 * s, true)
			draw_colored_polygon(_unit_pts(c, g, [[-0.5, 0.36], [-0.56, -0.3], [-0.26, -0.02], [0, -0.46],
				[0.26, -0.02], [0.56, -0.3], [0.5, 0.36]]), lit)
		"prudencia": # a raised shield inside a ring
			draw_arc(c, g * 0.86, 0, TAU, 28, col, 1.3 * s, true)
			draw_colored_polygon(_unit_pts(c, g, [[-0.48, -0.42], [0.48, -0.42], [0.48, 0.0], [0, 0.5], [-0.48, 0.0]]), lit)
			draw_line(c + Vector2(0, -0.3) * g, c + Vector2(0, 0.3) * g, col.darkened(0.85), 1.3 * s, true)
		"prontidao": # a shield with a lightning bolt: stays ready after attacking
			draw_colored_polygon(_unit_pts(c, g, [[-0.6, -0.62], [0.6, -0.62], [0.6, 0.05], [0, 0.78], [-0.6, 0.05]]), lit)
			draw_colored_polygon(_unit_pts(c, g, [[0.12, -0.5], [-0.26, 0.08], [0.0, 0.08], [-0.12, 0.56], [0.28, -0.06],
				[0.02, -0.06]]), col.darkened(0.85))
		"salvaguarda": # a crosshair crossed out: it can't be aimed at
			draw_arc(c, g * 0.55, 0, TAU, 24, lit, 1.2 * s, true)
			for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + dir * g * 0.3, c + dir * g * 0.85, lit, 1.2 * s, true)
			draw_line(c + Vector2(-0.7, 0.7) * g, c + Vector2(0.7, -0.7) * g, Color("#ff7f6e"), 1.6 * s, true)
		"eterea": # a little ghost with a wavy hem
			var ghost := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				ghost.append(c + Vector2(cos(a) * 0.5, -0.1 + sin(a) * 0.6) * g)
			ghost.append_array(_unit_pts(c, g, [[0.5, 0.62], [0.25, 0.42], [0, 0.62], [-0.25, 0.42], [-0.5, 0.62]]))
			draw_colored_polygon(ghost, Color(lit, 0.85))
			for x in [-0.18, 0.18]:
				draw_circle(c + Vector2(x, -0.12) * g, 0.09 * g + 0.3 * s, col.darkened(0.85))
		"vulneravel": # an open shield with a split down its center
			draw_colored_polygon(_unit_pts(c, g, [[-0.62, -0.62], [0.62, -0.62], [0.52, 0.18], [0, 0.78], [-0.52, 0.18]]), lit)
			draw_line(c + Vector2(0.12, -0.45) * g, c + Vector2(-0.08, -0.02) * g, col.darkened(0.82), 1.4 * s, true)
			draw_line(c + Vector2(-0.08, -0.02) * g, c + Vector2(0.12, 0.05) * g, col.darkened(0.82), 1.4 * s, true)
			for sx in [-0.8, 0.8]:
				draw_line(c + Vector2(sx * 0.4, -0.15) * g, c + Vector2(sx * 0.9, -0.45) * g, lit, 1.2 * s, true)
		"repulsao": # a crosshair pushed away: four arrowheads point out of the ring, aiming costs extra. Its number overlays the larger, centered icon.
			var aim := c
			var ag := g * 0.96 if amount > 0 else g
			draw_circle(aim, ag * 0.2, lit)
			draw_arc(aim, ag * 0.42, 0, TAU, 24, lit, 1.1 * s, true)
			for dir: Vector2 in [Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(), Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()]:
				var side := dir.orthogonal()
				var tip := aim + dir * ag * 0.92
				var base := aim + dir * ag * 0.6
				draw_colored_polygon(PackedVector2Array([tip, base + side * ag * 0.2, base - side * ag * 0.2]), lit)
			if amount > 0 and battlefield_stats_only:
				_draw_badge_number(self, c, r, str(amount), Color("#e8f6ff"))
			elif amount > 0:
				var num_fs := r * (0.9 if amount < 10 else 0.72) * 1.42
				_text(UITheme.font("heavy"), str(amount), c + Vector2(0, 0.32 * num_fs), num_fs, Color("#e8f6ff"))
		"inerte": # a crossed-out spark: this unit cannot act or turn
			draw_arc(c, g * 0.62, 0, TAU, 24, lit, 1.2 * s, true)
			draw_line(c + Vector2(-0.65, 0.65) * g, c + Vector2(0.65, -0.65) * g, lit, 1.6 * s, true)
		"roubo_de_vida": # a heart with a dark highlight: the damage dealt flows back into the Leader's life
			for sx in [-1.0, 1.0]:
				draw_circle(c + Vector2(sx * 0.28, -0.2) * g, 0.34 * g, lit)
			draw_colored_polygon(_unit_pts(c, g, [[-0.6, -0.06], [0.6, -0.06], [0, 0.7]]), lit)
			draw_arc(c + Vector2(-0.28, -0.2) * g, 0.2 * g, PI * 0.9, PI * 1.5, 8, col.darkened(0.8), 1.1 * s, true)
		"toque_letal": # an open hand with a skull floating above the palm: whatever it touches dies
			var bone := Color("#f4eedb")
			var socket := col.darkened(0.88)
			draw_circle(c + Vector2(0, -0.38) * g, 0.62 * g, Color(col, 0.16)) # the glow around the skull
			draw_circle(c + Vector2(0, -0.42) * g, 0.4 * g, bone) # cranium
			draw_colored_polygon(_unit_pts(c, g, [[-0.22, -0.2], [0.22, -0.2], [0.18, 0.1], [-0.18, 0.1]]), bone) # jaw
			for sx in [-1.0, 1.0]: # eye sockets
				draw_circle(c + Vector2(sx * 0.15, -0.44) * g, 0.1 * g + 0.2 * s, socket)
			draw_colored_polygon(_unit_pts(c, g, [[0, -0.3], [-0.05, -0.18], [0.05, -0.18]]), socket) # nose
			for sx in [-0.07, 0.07]: # teeth gaps
				draw_line(c + Vector2(sx, -0.02) * g, c + Vector2(sx, 0.09) * g, socket, 0.7 * s)
			for sx in [-0.34, 0.0, 0.34]: # sparks of power between the skull and the hand
				draw_circle(c + Vector2(sx, 0.2 + absf(sx) * 0.15) * g, 0.045 * g + 0.2 * s, Color(lit, 0.85))
			# the hand, palm up: four fingers rising and a thumb on the side
			var finger_tops := [[-0.46, 0.42], [-0.16, 0.34], [0.14, 0.34], [0.44, 0.42]]
			for finger in finger_tops:
				var base := c + Vector2(finger[0], 0.62) * g
				var tip := c + Vector2(finger[0], finger[1]) * g
				draw_line(base, tip, lit, 0.24 * g, true)
				draw_circle(tip, 0.12 * g, lit)
			draw_line(c + Vector2(0.48, 0.74) * g, c + Vector2(0.78, 0.5) * g, lit, 0.24 * g, true) # thumb
			draw_circle(c + Vector2(0.78, 0.5) * g, 0.12 * g, lit)
			draw_colored_polygon(_unit_pts(c, g, [[-0.58, 0.58], [0.58, 0.58], [0.5, 0.86], [-0.5, 0.86]]), lit) # palm
		"regeneracao": # a healing cross inside a ring: the damage closes up again
			draw_arc(c, g * 0.86, 0, TAU, 28, col, 1.2 * s, true)
			draw_colored_polygon(_unit_pts(c, g, [[-0.14, -0.58], [0.14, -0.58], [0.14, -0.14], [0.58, -0.14], [0.58, 0.14],
				[0.14, 0.14], [0.14, 0.58], [-0.14, 0.58], [-0.14, 0.14], [-0.58, 0.14], [-0.58, -0.14], [-0.14, -0.14]]), lit)

## Rapidez: a forward-leaning runner, with a separate numeric plaque below.
func _draw_rapidez_runner(c: Vector2, r: float, s: float, tint: Color, amount: int) -> void:
	var ink := Color("#e5fff4")
	var trails := Color(tint.lightened(0.12), 0.9)
	for streak: Array in [[-0.74, -0.50, -0.42], [-0.82, -0.32, -0.57], [-0.70, -0.14, -0.48]]:
		draw_line(c + Vector2(streak[0], streak[1]) * r, c + Vector2(streak[2], streak[1]) * r, trails, 1.10 * s, true)
	var body := Vector2(-0.10, -0.12)
	var shoulder := Vector2(0.20, -0.48)
	draw_circle(c + Vector2(0.40, -0.65) * r, 0.13 * r, ink, true)
	for limb: Array in [
		[shoulder, body, Vector2(-0.30, 0.10), Vector2(-0.58, 0.08)],
		[body, Vector2(0.23, -0.17), Vector2(0.46, 0.10)],
		[shoulder, Vector2(0.42, -0.34), Vector2(0.61, -0.51)],
		[shoulder, Vector2(-0.08, -0.44), Vector2(-0.24, -0.26)],
	]:
		var stroke := PackedVector2Array()
		for joint: Vector2 in limb:
			stroke.append(c + joint * r)
		draw_polyline(stroke, ink, 1.55 * s, true)
	if battlefield_stats_only:
		var board_plate := Rect2(c + Vector2(-0.48, 0.10) * r, Vector2(0.96, 0.78) * r)
		draw_rect(board_plate, Color("#081a20"))
		draw_rect(board_plate, Color("#60958c"), false, maxf(0.65, 0.60 * s))
		_draw_badge_number(self, board_plate.get_center(), r * 0.78, str(amount), ink)
		return
	var plate := Rect2(c + Vector2(-0.34, 0.21) * r, Vector2(0.68, 0.66) * r)
	draw_rect(plate, Color("#081a20"))
	draw_rect(plate, Color("#60958c"), false, maxf(0.65, 0.60 * s))
	var font := UITheme.font("heavy")
	var numeral := str(amount)
	var font_px := maxi(7, int(roundf(r * 1.08)))
	var w := font.get_string_size(numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x
	var baseline := plate.get_center().y + (font.get_ascent(font_px) - font.get_descent(font_px)) * 0.5
	draw_string(font, _snap(Vector2(c.x - w * 0.5, baseline)), numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, ink)


static func _unit_pts(c: Vector2, r: float, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(p[0], p[1]) * r)
	return out

## True when the card has a static rule: a "scale" effect, adjacent Armadura or a spell discount. Cost reductions are not
## here: they work from the hand too, so they are a Condicional, never a Constante (which only works on the board).
static func _has_always_on_rule(cd: Dictionary) -> bool:
	if cd.has("adjacent_armor") or cd.has("spell_discount") or cd.get("unblockable_by_poisoned", false):
		return true
	for e in cd.get("effects", []):
		if not e.has("trigger") and not e.has("listen") and e.get("action", "") == "scale":
			return true
	return false

## The engine hooks this before a creature dies; the printed rule is not an Ao Morrer trigger.
static func _is_death_replacement_rule(e: Dictionary) -> bool:
	return e.get("trigger", "") == "on_death" and bool(e.get("instead_of_death", false))


## True when the card has an automatic effect that waits for a condition (see the Condicional tag).
static func _has_conditional_rule(cd: Dictionary) -> bool:
	if cd.has("lethal_ward") or cd.has("death_ward") or cd.has("banish_what_it_kills"):
		return true
	for e in cd.get("effects", []):
		if _is_death_replacement_rule(e) or (e.has("listen") and CardDB.display_trigger_id(e) == "") or (not e.has("trigger") and e.get("action", "") == "cost_reduction"):
			return true
	return false

func _panel_lines(cd: Dictionary) -> Array:
	var kws: Array = _keywords(cd).duplicate()
	if inst.has("shield"):
		kws.erase("escudo")
		if inst["shield"]:
			kws.push_front("escudo")
	# the live Escudo Mágico / Supremo get their own colored tag below, so the printed keyword would repeat it
	if inst.has("magic_shield"):
		kws.erase("escudo_magico")
	if inst.has("supreme_shield"):
		kws.erase("escudo_supremo")
	var out := []
	if cd["type"] != "unit":
		# spells never get here: they print their rules text and carry the speed badge instead
		# the kind (Artefato — Local / Equipamento) is written on the type plate; only a speed is worth a line here
		var spd: String = {"rapido": "RÁPIDO", "instantaneo": "INSTANTÂNEO"}.get(cd.get("speed", "lento"), "")
		if spd != "":
			out.append([[spd, Color("#ffd27a")]])
	# tags: keywords first, then trigger names (full text lives in the overlay)
	var tags: Array = []
	if not silence_badge_hidden and inst.get("over", {}).get("silenced", false):
		tags.append(["Silenciada", SILENCE_COL])
	for dot_id in ["queimadura", "veneno", "sangramento", "congelar"]: # TEMP "congelar": pseudo 4th marker for the status-badge scenario
		var dot_amount := dot_marker_count_of_view(inst, dot_id)
		if dot_amount > 0:
			var caption := "Queimadura" if dot_id == "queimadura" else "%s %d" % [CardDB.keyword(dot_id)["name"], dot_amount]
			tags.append([caption, dot_badge_color(dot_id).lightened(0.18)])
	var heal_block_turns := heal_block_turns_left_of_view(inst)
	if heal_block_turns > 0:
		tags.append(["%s %d" % [CardDB.keyword("sem_cura")["name"], heal_block_turns], HEAL_BLOCK_COL.lightened(0.15)])
	if inst.has("condemned_turn"):
		tags.append([CardDB.keyword("condenada")["name"], DOOM_COL.lightened(0.15)])
	if inst.has("frozen"):
		tags.append(["Congelada", FROST])
	if inst.has("stunned"):
		tags.append(["Atordoada", STUN_COL.lightened(0.2)])
	if inst.get("magic_shield", false):
		tags.append([CardDB.keyword("escudo_magico")["name"], Color("#c9a8ff")])
	if inst.get("supreme_shield", false):
		tags.append([CardDB.keyword("escudo_supremo")["name"], Color("#ffd86b")])
	for kw in kws:
		if kw == "ataque_duplo":
			continue # drawn below with its attack counter
		var tag_name: String = toxico_tag_of_view(cd, inst) if kw == "toxico" else CardDB.keyword(kw)["name"]
		if kw == "repulsao":
			tag_name = repulsao_tag_of_view(cd, inst)
		elif kw == "preparar":
			tag_name = "Preparar %d" % int(cd.get("preparar_cost", 0))
		tags.append([tag_name, Color("#9fe3ff") if kw in ["escudo", "repulsao"] else Color("#ffe7a0")])
	var armor_value := armor_of_view(cd, inst)
	if armor_value > 0:
		tags.append(["%s %d" % [CardDB.keyword("armadura")["name"], armor_value], Color("#c9d6e6")])
	# Rapidez keyword: Rapidez 0 goes unmentioned and 1-3 read as "Rapidez 1-3"
	# (a frozen unit has its Rapidez suppressed, so the tag is hidden until it thaws)
	var rapidez_level := rapidez_of_view(cd, inst)
	if rapidez_level > 0 and not inst.has("frozen") and not inst.has("stunned"):
		tags.append(["%s %d" % [CardDB.keyword("rapidez")["name"], rapidez_level], Color("#ffd27a")])
	# Crítico X: the level reads on the tag ("Crítico 2"); the glossary in the overlay gives the chance
	var critico_level := critico_of_view(cd, inst)
	if critico_level > 0:
		tags.append(["%s %d" % [CardDB.keyword("critico")["name"], critico_level], Color("#ff9d6e")])
	# Ataque Duplo: printed, or earned in play (Vael at Crítico 4). On the board it counts the attacks
	# already made this turn ("Ataque Duplo 1/2"), so a tapped unit still showing it has one more swing
	if attacks_allowed_of_view(cd, inst) >= 2:
		var double_attack_name: String = CardDB.keyword("ataque_duplo")["name"]
		if inst.has("damage"):
			double_attack_name += " %d/2" % int(inst.get("attacks_made", 0))
		tags.append([double_attack_name, Color("#ff9d6e")])
	# Súbito (N): N is the full cost of summoning it at Rápido speed
	if cd.has("subito"):
		tags.append(["%s (%d)" % [CardDB.keyword("subito")["name"], int(cd["subito"])], Color("#ffd27a")])
	var seen := {}
	var lunar_upkeep_tag: Array = []
	# Moon forms are resolved by the upkeep step itself, not by an ordinary queued effect.
	if not inst.get("over", {}).get("silenced", false) and not cd.get("moon_form", {}).is_empty():
		var upkeep := "on_turn_start"
		var upkeep_name: String = CardDB.data()["triggers"][upkeep]["name"]
		lunar_upkeep_tag = [CommanderWordingScript.render(upkeep_name, commander_rules), TRIGGER_COL]
		tags.append(lunar_upkeep_tag)
		seen[upkeep] = true
	for e in cd.get("effects", []):
		# A shout is presentation only; its timing hook is not a printed ability.
		if e.get("action", "") == "shout" or _is_death_replacement_rule(e):
			continue
		var trg: String = CardDB.display_trigger_id(e)
		if trg == "" or trg == "on_play" or seen.has(trg) or not CardDB.data()["triggers"].has(trg):
			continue
		# A trigger tied to one specific card (Luto de Vael: only Myrra dying) is too specific for
		# the generic tag "Aliado Morre"; the card text explains it instead
		if e.has("dying_card"):
			continue
		seen[trg] = true
		var trigger_tag_name: String = CardDB.data()["triggers"][trg]["name"]
		var trigger_tag_color := TRIGGER_COL
		# a Constante that depends on the deck (Ottilia) says live whether it is on: "Constante · ATIVA" / "· INATIVA"
		if trg == "constante" and inst.has("constant_conditions"):
			var all_hold := true
			for condition in inst["constant_conditions"]:
				all_hold = all_hold and bool(condition["holds"])
			trigger_tag_name += " · ATIVA" if all_hold else " · INATIVA"
			trigger_tag_color = Color("#7be08a") if all_hold else Color(UITheme.TEXT, 0.55)
		tags.append([CommanderWordingScript.render(trigger_tag_name, commander_rules), trigger_tag_color])
	# Constante: a rule that is always on (cost reductions, scaling, adjacent Armadura) and has no trigger of its own
	if not seen.has("constante") and _has_always_on_rule(cd):
		tags.append([CardDB.data()["triggers"]["constante"]["name"], TRIGGER_COL])
	# Condicional: the effect waits for a situation and fires by itself when it happens. Shown for any
	# unlabelled listener and for artifacts whose rule lives only in the text (Câmara de Êxtase), so the
	# box on the card is not left empty
	if _has_conditional_rule(cd):
		var conditional_name: String = CardDB.data()["triggers"]["condicional"]["name"]
		# cards that limit their Condicional per turn (Seymour) show "(usados/limite)", live on the board
		if inst.has("conditional_uses_now"):
			conditional_name += " (%d/%d)" % [int(inst["conditional_uses_now"]), int(cd["conditional_uses_per_turn"])]
		# effects that fire every N events (Mali) show their live counts, e.g. "(1/2 · 0/2)"
		if inst.has("event_counters"):
			var counts: Array = []
			for counter in inst["event_counters"]:
				if counter.get("marker", "") not in ["sedimento", "entropia"]:
					counts.append("%d/%d" % [int(counter["count"]), int(counter["goal"])])
			if not counts.is_empty():
				conditional_name += " (%s)" % " · ".join(counts)
		tags.append([conditional_name, TRIGGER_COL])
	if cd.has("activated"):
		var activate_name: String = CardDB.data()["triggers"]["on_activate"]["name"]
		# an artifact that stores Momentum shows "(guardado/limite)"
		if inst.has("stored_momentum"):
			activate_name += " (%d/%d)" % [int(inst["stored_momentum"]), int(cd["momentum_store"])]
		tags.append([activate_name, TRIGGER_COL])
	if cd.has("transform"):
		tags.append([CardDB.data()["triggers"]["transform"]["name"], TRIGGER_COL])
	if tags.size() <= 2 and out.is_empty():
		for tg in tags:
			out.append([tg])
	elif not lunar_upkeep_tag.is_empty() and tags.size() == 4 and out.is_empty():
		# A lunar card with three other tags (the wolf form) needs a whole row for upkeep.
		var other_tags := tags.duplicate()
		other_tags.erase(lunar_upkeep_tag)
		out.append(other_tags.slice(0, 2))
		out.append([lunar_upkeep_tag])
		out.append(other_tags.slice(2))
	elif tags.size() > 0:
		var half := (tags.size() + 1) / 2
		out.append(tags.slice(0, half))
		if tags.size() > half:
			out.append(tags.slice(half))
	if out.is_empty() and cd.get("token", false):
		out.append([["FICHA", Color(UITheme.TEXT, 0.6)]])
	if out.is_empty() and cd["type"] == "unit":
		var rarity_label := rarity_name(String(cd["rarity"])).to_upper()
		if CardDB.is_unit_artifact(cd):
			rarity_label += " · ARTEFATO"
		out.append([[rarity_label, Color(UITheme.TEXT, 0.45)]])
	return out

const BACK_LOGO := "UCLA"
const BACK_INK := Color("#100c22")
const BACK_VIOLET := Color("#9d86ff")
const BACK_GEM := Color("#7b4dff")

func _draw_back(r: Rect2, s: float, trim: Color) -> void:
	var inner := r.grow(-7 * s)
	var c := r.get_center()
	_rrect_fill(inner, 5 * s, Color("#17122e"))
	# diamond lattice, fading out near the middle so the logo stands on a clean field
	var step := 11.0 * s
	var row := 0
	var y := inner.position.y + step / 2
	while y < inner.end.y:
		var x := inner.position.x + (step / 2 if row % 2 == 0 else step)
		while x < inner.end.x - 2 * s:
			var fade := clampf(Vector2(x, y).distance_to(c) / (52 * s), 0.2, 1.0)
			_diamond(Vector2(x, y), 1.8 * s, Color(trim, 0.16 * fade))
			x += step
		y += step / 2
		row += 1
	_draw_back_sheen(inner)
	_rrect_line(inner, 5 * s, Color(trim, 0.6), 1.2 * s)
	_rrect_line(inner.grow(-3 * s), 3 * s, Color(trim, 0.22), 0.8 * s)
	for corner_side in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_draw_back_corner(inner.grow(-6 * s), corner_side, s, trim)
	_draw_back_crest(c, s, trim)
	_draw_back_logo(c, s)
	for glint_y in [inner.position.y + 13 * s, inner.end.y - 13 * s]:
		_draw_glint(Vector2(c.x, glint_y), 5 * s, Color(trim, 0.9))
		for side in [-1.0, 1.0]:
			draw_circle(Vector2(c.x + side * 8 * s, glint_y), 0.9 * s, Color(trim, 0.6))

## Two faint diagonal stripes of light across the back, like foil catching the lamp.
func _draw_back_sheen(inner: Rect2) -> void:
	var outline := PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)])
	var w := inner.size.x
	for stripe in [[0.62, 0.86, 0.045], [0.92, 0.98, 0.03]]:
		var band := PackedVector2Array([
			inner.position + Vector2(w * stripe[0], 0), inner.position + Vector2(w * stripe[1], 0),
			Vector2(inner.position.x + w * (stripe[1] - 0.7), inner.end.y), Vector2(inner.position.x + w * (stripe[0] - 0.7), inner.end.y)])
		for piece in Geometry2D.intersect_polygons(outline, band):
			draw_colored_polygon(piece, Color(1, 1, 1, stripe[2]))

## Gold bracket in one corner of the back: two arms ending in rivets, a gem at the bend and a little tick inward.
func _draw_back_corner(area: Rect2, side: Vector2, s: float, trim: Color) -> void:
	var corner := area.get_center() + Vector2(side.x * area.size.x / 2, side.y * area.size.y / 2)
	var arm_x := corner + Vector2(-side.x * 15 * s, 0)
	var arm_y := corner + Vector2(0, -side.y * 15 * s)
	draw_polyline(PackedVector2Array([arm_y, corner, arm_x]), Color(trim, 0.85), 1.1 * s, true)
	for arm_end in [arm_x, arm_y]:
		draw_circle(arm_end, 1.3 * s, Color(trim, 0.85))
	draw_line(corner - side * 3.5 * s, corner - side * 7 * s, Color(trim, 0.5), 0.9 * s, true)
	draw_circle(corner - side * 8.5 * s, 1.0 * s, Color(trim, 0.5))
	_diamond(corner, 2.8 * s, UITheme.GOLD_LIGHT)

## The emblem behind the logo: violet glow, sunburst, a tall gold rhombus, a crown on top and a gem below.
func _draw_back_crest(c: Vector2, s: float, trim: Color) -> void:
	for i in 6:
		draw_circle(c, (44 - i * 4) * s, Color(BACK_VIOLET, 0.03))
	for i in 16:
		var a := i * TAU / 16
		var length := (50 if i % 2 == 0 else 38) * s
		draw_line(c + Vector2(cos(a), sin(a)) * 16 * s, c + Vector2(cos(a), sin(a)) * length, Color(trim, 0.13), 0.8 * s, true)
	var half_w := 30.0 * s
	var half_h := 46.0 * s
	var rhombus := PackedVector2Array([c + Vector2(0, -half_h), c + Vector2(half_w, 0), c + Vector2(0, half_h), c + Vector2(-half_w, 0)])
	draw_colored_polygon(rhombus, BACK_INK)
	draw_polyline(rhombus + PackedVector2Array([rhombus[0]]), trim, 1.5 * s, true)
	var inner_rhombus := _grow(rhombus, c, 0.84)
	draw_polyline(inner_rhombus + PackedVector2Array([inner_rhombus[0]]), Color(trim, 0.45), 0.8 * s, true)
	_diamond(c + Vector2(0, -half_h), 2.6 * s, UITheme.GOLD_LIGHT)
	_diamond(c + Vector2(0, half_h), 2.6 * s, UITheme.GOLD_LIGHT)
	_draw_back_crown(c + Vector2(0, -22 * s), s, trim)
	_draw_back_gem(c + Vector2(0, 23 * s), 4.2 * s, trim)
	# ribbon with notched ends, the logo sits on it
	var ribbon_w := 47.0 * s
	var ribbon_h := 11.5 * s
	var notch := 5.0 * s
	var ribbon := PackedVector2Array([
		c + Vector2(-ribbon_w, -ribbon_h), c + Vector2(ribbon_w, -ribbon_h), c + Vector2(ribbon_w - notch, 0),
		c + Vector2(ribbon_w, ribbon_h), c + Vector2(-ribbon_w, ribbon_h), c + Vector2(-ribbon_w + notch, 0)])
	draw_colored_polygon(ribbon, Color("#1c1440"))
	draw_polyline(ribbon + PackedVector2Array([ribbon[0]]), Color(trim, 0.9), 1.1 * s, true)
	for edge_y in [-ribbon_h + 2.2 * s, ribbon_h - 2.2 * s]:
		draw_line(c + Vector2(-ribbon_w + notch, edge_y), c + Vector2(ribbon_w - notch, edge_y), Color(trim, 0.3), 0.6 * s, true)

func _draw_back_crown(base_center: Vector2, s: float, trim: Color) -> void:
	var half := 7.0 * s
	var height := 7.5 * s
	var b := base_center
	var crown := PackedVector2Array([
		b + Vector2(-half, 0), b + Vector2(-half - 1 * s, -height), b + Vector2(-half * 0.45, -height * 0.45),
		b + Vector2(0, -height * 1.25), b + Vector2(half * 0.45, -height * 0.45), b + Vector2(half + 1 * s, -height), b + Vector2(half, 0)])
	draw_colored_polygon(crown, trim)
	draw_line(b + Vector2(-half, 0.8 * s), b + Vector2(half, 0.8 * s), UITheme.GOLD_LIGHT, 1.2 * s, true)
	for tip in [crown[1], crown[3], crown[5]]:
		draw_circle(tip, 1.1 * s, UITheme.GOLD_LIGHT)

## Round violet cabochon in a gold setting, with a small highlight.
func _draw_back_gem(c: Vector2, radius: float, trim: Color) -> void:
	draw_circle(c, radius + 1.2 * radius / 4.2, trim)
	draw_circle(c, radius, BACK_GEM.darkened(0.35))
	draw_circle(c + Vector2(0, radius * 0.15), radius * 0.72, BACK_GEM)
	draw_circle(c + Vector2(-radius * 0.35, -radius * 0.35), radius * 0.28, Color(1, 1, 1, 0.75))

## "UCLA" in embossed gold: dark outline, a shadow under the letters, a light rim above and the gold face on top.
func _draw_back_logo(c: Vector2, s: float) -> void:
	var font := UITheme.font("back_logo")
	var font_size := int(round(27 * s))
	var text_width := font.get_string_size(BACK_LOGO, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := Vector2(c.x - text_width / 2, c.y + font_size * 0.3)
	draw_string_outline(font, baseline + Vector2(0, 1.6 * s), BACK_LOGO, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(2, int(3 * s)), Color(0, 0, 0, 0.75))
	draw_string_outline(font, baseline, BACK_LOGO, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(2, int(2.4 * s)), BACK_INK)
	draw_string(font, baseline + Vector2(0, 1.0 * s), BACK_LOGO, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UITheme.GOLD_DARK)
	draw_string(font, baseline + Vector2(0, -0.7 * s), BACK_LOGO, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UITheme.GOLD_LIGHT)
	draw_string(font, baseline, BACK_LOGO, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UITheme.GOLD)

## Art stand-in for cards without a portrait: gradient, glow, essence sigil.
func _placeholder(art: Rect2, cd: Dictionary, col: Color, s: float) -> void:
	_window_vgrad(art,col.darkened(0.15), col.darkened(0.75))
	var c := art.get_center() + Vector2(0, 2 * s)
	for i in 8:
		draw_circle(c, (46 - i * 5) * s, Color(col.lightened(0.4), 0.05))
	var kind: String = String(CardDB.essences_of(cd)[0]) if cd["type"] == "unit" else ("equipment" if CardDB.is_equipment(cd) else cd["type"])
	_draw_flat_sigil(kind, c, 26 * s)
	if battlefield_stats_only:
		return
	var f := UITheme.font("title_bold")
	var initial := String(cd["name"]).substr(0, 1)
	_text(f, initial, Vector2(art.end.x - 12 * s, art.end.y - 6 * s), 13 * s, Color(1, 1, 1, 0.35))

## Faint outline of the card's domain symbols behind the text panel's content (one per domain, side by side).
func _draw_panel_watermark(panel: Rect2, cd: Dictionary, s: float) -> void:
	var domains: Array = CardDB.essences_of(cd).slice(0, MAX_SHOWN_DOMAINS)
	var radius := panel.size.y * 0.4
	var spacing := radius * 2.4
	var color := Color(SIGIL_COLOR, 0.24) # the panel is dark on every frame, Devoção included
	var width := maxf(1.0, 1.1 * s)
	for k in domains.size():
		var center := panel.get_center() + Vector2((k - (domains.size() - 1) / 2.0) * spacing, 0)
		_draw_outline_sigil(String(domains[k]), center, radius, color, width)

## Same shapes as _draw_flat_sigil, but only the contour.
func _draw_outline_sigil(kind: String, c: Vector2, r: float, color: Color, width: float) -> void:
	if kind == "trevas":
		draw_arc(c + Vector2(0, -r * 0.22), r * 0.62 * 1.15, 0, TAU, 32, color, width, true)
		var u := r * 1.15
		for side in [-1.0, 1.0]:
			draw_polyline(PackedVector2Array([c + Vector2(side * u * 0.3, u * 0.3), c + Vector2(side * u * 0.34, u * 0.7)]), color, width, true)
			draw_arc(c + Vector2(side * u * 0.27, -u * 0.14), u * 0.19, 0, TAU, 12, color, width, true)
		draw_polyline(PackedVector2Array([c + Vector2(-u * 0.34, u * 0.7), c + Vector2(u * 0.34, u * 0.7)]), color, width, true)
	elif kind == "furia":
		for i in 3:
			var shift := (i - 1) * 0.42 - 0.11
			var claw := PackedVector2Array([c + Vector2(shift + 0.3, -1) * r, c + Vector2(shift + 0.62, -1) * r, c + Vector2(shift - 0.4, 0.95) * r])
			draw_polyline(claw + PackedVector2Array([claw[0]]), color, width, true)
	else:
		var outline := _sigil(kind, c, r)
		draw_polyline(outline + PackedVector2Array([outline[0]]), color, width, true)

## A domain's symbol as one flat SIGIL_COLOR shape, in the spirit of the Magic colour symbols: it only
## says "this domain" and is not literal (Fúria is claw marks, not fire, since it is not only fire).
func _draw_flat_sigil(kind: String, c: Vector2, r: float) -> void:
	if kind == "trevas":
		_skull(c, r * 1.15)
	elif kind == "furia":
		# three claw slashes, each a triangle that tapers to a point at the bottom-left
		for i in 3:
			var shift := (i - 1) * 0.42 - 0.11
			draw_colored_polygon(PackedVector2Array([c + Vector2(shift + 0.3, -1) * r, c + Vector2(shift + 0.62, -1) * r,
					c + Vector2(shift - 0.4, 0.95) * r]), SIGIL_COLOR)
	else:
		draw_colored_polygon(_sigil(kind, c, r), SIGIL_COLOR)

## Trevas sigil: a flat skull (cranium, jaw, dark sockets, nose and teeth gaps).
func _skull(c: Vector2, r: float) -> void:
	var hollow := Color("#050506")
	draw_circle(c + Vector2(0, -r * 0.22), r * 0.62, SIGIL_COLOR)
	draw_rect(Rect2(c + Vector2(-r * 0.34, r * 0.18), Vector2(r * 0.68, r * 0.52)), SIGIL_COLOR)
	for i in 3: # teeth gaps
		var tx := c.x - r * 0.12 + i * r * 0.12
		draw_line(Vector2(tx, c.y + r * 0.46), Vector2(tx, c.y + r * 0.7), hollow, maxf(r * 0.05, 1.0))
	for sx in [-1.0, 1.0]:
		draw_circle(c + Vector2(sx * r * 0.27, -r * 0.14), r * 0.19, hollow)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.02), c + Vector2(-r * 0.08, r * 0.2), c + Vector2(r * 0.08, r * 0.2)]), hollow)

func _sigil(kind: String, c: Vector2, r: float) -> PackedVector2Array:
	var n: Array
	match kind:
		"fluxo": # water drop
			var out := PackedVector2Array([c + Vector2(0, -r)])
			for i in 13:
				var a := deg_to_rad(-30 + i * 20)
				out.append(c + Vector2(0, r * 0.25) + Vector2(cos(a), sin(a)) * r * 0.62)
			return out
		"spell":
			var out := PackedVector2Array()
			for i in 16:
				var a := i * TAU / 16 - PI / 2
				out.append(c + Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.38))
			return out
		"tormenta": # lightning bolt
			n = [[0.2, -1], [-0.55, 0.12], [-0.05, 0.12], [-0.25, 1], [0.6, -0.2], [0.08, -0.2], [0.5, -1]]
		"natureza": # leaf
			n = [[0, -1], [0.55, -0.45], [0.7, 0.15], [0.3, 0.7], [0.04, 0.58], [0.04, 1], [-0.04, 1], [-0.04, 0.58], [-0.3, 0.7], [-0.7, 0.15], [-0.55, -0.45]]
		"montanha": # faceted boulder
			n = [[-0.3, -0.85], [0.35, -0.9], [0.9, -0.2], [0.75, 0.6], [0.1, 0.9], [-0.7, 0.65], [-0.95, -0.15]]
		"devocao": # four-point radiant star
			n = [[0, -1], [0.18, -0.38], [0.7, -0.7], [0.38, -0.18], [1, 0], [0.38, 0.18], [0.7, 0.7], [0.18, 0.38], [0, 1], [-0.18, 0.38], [-0.7, 0.7], [-0.38, 0.18], [-1, 0], [-0.38, -0.18], [-0.7, -0.7], [-0.18, -0.38]]
		"equipment":
			n = [[0, -1], [0.14, -0.82], [0.14, 0.3], [0.5, 0.3], [0.5, 0.44], [0.1, 0.44], [0.1, 0.9], [-0.1, 0.9], [-0.1, 0.44], [-0.5, 0.44], [-0.5, 0.3], [-0.14, 0.3], [-0.14, -0.82]]
		_:
			n = [[0, -1], [0.22, -0.22], [1, 0], [0.22, 0.22], [0, 1], [-0.22, 0.22], [-1, 0], [-0.22, -0.22]]
	var pts := PackedVector2Array()
	for p in n:
		pts.append(c + Vector2(p[0], p[1]) * r)
	return pts

## Standalone domain seal: metal bezel,
## body in the domain colour (two domains: split on a diagonal; three or more: one
## pie slice each) and the domain sigil. It names the domains even on cards that
## have a portrait, and on legendaries, whose gold frame shows none.
func _essence_badge(c: Vector2, r: float, cd: Dictionary, s: float) -> void:
	var ess: Array = CardDB.essences_of(cd).slice(0, MAX_SHOWN_DOMAINS)
	var disc := _shape("circle", c, r)
	var shadow := _grow(disc, c, 1.18)
	for i in shadow.size():
		shadow[i] += Vector2(0, 2 * s)
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
	draw_colored_polygon(_grow(disc, c, 1.16), UITheme.GOLD_DARK.darkened(0.3))
	draw_colored_polygon(_grow(disc, c, 1.1), UITheme.GOLD)
	var slices: Array = [PackedVector2Array()] ## one clip area per domain; an empty one means the whole disc
	var slice_centers: Array = [c]
	var slice_sigil_radius := r * 0.62
	if ess.size() == 2:
		slices = [
			PackedVector2Array([c + Vector2(-2, -2) * r, c + Vector2(0.7, -2) * r, c + Vector2(-0.7, 2) * r, c + Vector2(-2, 2) * r]),
			PackedVector2Array([c + Vector2(0.7, -2) * r, c + Vector2(2, -2) * r, c + Vector2(2, 2) * r, c + Vector2(-0.7, 2) * r])]
		slice_centers = [c + Vector2(-0.38, 0) * r, c + Vector2(0.38, 0) * r]
		slice_sigil_radius = r * 0.4
	elif ess.size() > 2:
		# pie slices, the first one starting at the top and going clockwise
		slices = []
		slice_centers = []
		slice_sigil_radius = r * (0.3 if ess.size() == 3 else 0.26)
		var slice_angle := TAU / ess.size()
		for k in ess.size():
			var start_angle := -PI / 2.0 + slice_angle * k
			var middle_angle := start_angle + slice_angle / 2.0
			slices.append(PackedVector2Array([c, c + Vector2.from_angle(start_angle) * 2.5 * r,
				c + Vector2.from_angle(middle_angle) * 2.5 * r, c + Vector2.from_angle(start_angle + slice_angle) * 2.5 * r]))
			slice_centers.append(c + Vector2.from_angle(middle_angle) * r * (0.5 if ess.size() == 3 else 0.52))
	for k in ess.size():
		var kind: String = ess[k]
		var col := Color("#232328") if kind == "trevas" else Color(CardDB.essence(kind)["color"])
		var disc_color := Color("#D0B974") if kind == "devocao" else (col.darkened(0.5) if col.get_luminance() > 0.35 else col) # Devoção keeps its pearl-amber badge fill
		_fill_clipped(self, disc, slices[k], disc_color) # flat colour: no gradient, no highlight
		_draw_flat_sigil(kind, slice_centers[k], slice_sigil_radius)
	var seam_color := Color(UITheme.GOLD_LIGHT, 0.8)
	if ess.size() == 2:
		draw_line(c + Vector2(0.35, -1) * r, c + Vector2(-0.35, 1) * r, seam_color, 1.0 * s, true)
	elif ess.size() > 2:
		for k in ess.size():
			var seam_angle := -PI / 2.0 + TAU / ess.size() * k
			draw_line(c, c + Vector2.from_angle(seam_angle) * r, seam_color, 1.0 * s, true)
	var rim := _grow(disc, c, 1.1)
	draw_polyline(rim + PackedVector2Array([rim[0]]), Color(UITheme.GOLD_LIGHT, 0.7), 0.9 * s, true)

static func _fill_clipped(canvas: CanvasItem, poly: PackedVector2Array, clip: PackedVector2Array, col: Color) -> void:
	if clip.is_empty():
		canvas.draw_colored_polygon(poly, col)
		return
	for piece in Geometry2D.intersect_polygons(poly, clip):
		canvas.draw_colored_polygon(piece, col)

static func rarity_name(rarity: String) -> String:
	var id := CardDB.canonical_rarity(rarity)
	return String(RARITY_LABELS.get(id, id))

## Same jewel on the card, the catalog filter and the deck summary.
static func draw_rarity_gem(canvas: CanvasItem, c: Vector2, r: float, rarity: String, trim: Color, time := 0.0) -> void:
	if rarity == "champion":
		_champion_gem(canvas, c, r, trim, time)
		return
	var col := Color("#2f5fd0") # Incomum: cobalt blue
	if rarity == "epic":
		col = Color("#9b4fd6")
	elif rarity in ["mythic"]:
		col = Color("#d0103a") # Mítica: ruby red
	var pts := PackedVector2Array()
	for p in [[0, -1.0], [0.85, -0.3], [0.85, 0.3], [0, 1.0], [-0.85, 0.3], [-0.85, -0.3]]:
		pts.append(c + Vector2(p[0], p[1]) * r)
	canvas.draw_colored_polygon(_grow(pts, c, 1.3), Color("#07060a"))
	canvas.draw_colored_polygon(pts, col.darkened(0.4))
	# facets
	canvas.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], c, pts[5]]), col.lightened(0.25))
	canvas.draw_colored_polygon(PackedVector2Array([pts[1], pts[2], pts[3], c]), col)
	canvas.draw_colored_polygon(PackedVector2Array([pts[5], c, pts[3], pts[4]]), col.darkened(0.2))
	canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), trim, 1.0, true)
	canvas.draw_circle(c + Vector2(-r * 0.3, -r * 0.4), r * 0.16, Color(1, 1, 1, 0.8))

## Champion gem, rarer than the legendary one: only slightly bigger (it must not cover the card text), eight-sided (the other gems are hexagons),
## every facet cycles through the rainbow, a white glint sweeps across it every few seconds and
## little stars twinkle around it. Moves with `time`, which keeps running on champion cards.
static func _champion_gem(canvas: CanvasItem, c: Vector2, r: float, trim: Color, time: float) -> void:
	c.y += r * 0.35 # sits lower on the frame so it stays clear of the card text
	r *= 1.2
	var outline := PackedVector2Array()
	for p in [[0, -1.15], [0.6, -0.7], [1.0, 0], [0.6, 0.7], [0, 1.15], [-0.6, 0.7], [-1.0, 0], [-0.6, -0.7]]:
		outline.append(c + Vector2(p[0], p[1]) * r)
	# soft pulsing aura behind the gem
	var pulse := 0.5 + 0.5 * sin(time * 3.0)
	canvas.draw_circle(c, r * (1.9 + 0.2 * pulse), Color(1, 1, 1, 0.10 + 0.08 * pulse))
	canvas.draw_colored_polygon(_grow(outline, c, 1.25), Color("#07060a"))
	# one triangle per side, each with its own hue that slowly rotates around the colour wheel;
	# the facets facing up-left are lighter, the ones facing down-right darker
	for i in outline.size():
		var hue := fposmod(time * 0.2 + i / float(outline.size()) * 0.6, 1.0)
		var facing_light := 0.5 + 0.5 * cos((float(i) - 6.5) / outline.size() * TAU)
		var facet_color := Color.from_hsv(hue, 0.8, 0.6 + 0.4 * facing_light)
		canvas.draw_colored_polygon(PackedVector2Array([outline[i], outline[(i + 1) % outline.size()], c]), facet_color)
	canvas.draw_polyline(outline + PackedVector2Array([outline[0]]), trim, 1.0, true)
	# white glint sweeping left to right once every 2.8 s (the rest of the cycle it rests)
	var sweep := fposmod(time, 2.8) / 0.9
	if sweep < 1.0:
		var band_x := lerpf(-1.4, 1.4, sweep) * r
		var band := PackedVector2Array([c + Vector2(band_x - 0.35 * r, -1.3 * r), c + Vector2(band_x + 0.1 * r, -1.3 * r),
			c + Vector2(band_x - 0.1 * r, 1.3 * r), c + Vector2(band_x - 0.55 * r, 1.3 * r)])
		for piece in Geometry2D.intersect_polygons(band, outline):
			if not Geometry2D.triangulate_polygon(piece).is_empty():
				canvas.draw_colored_polygon(piece, Color(1, 1, 1, 0.75))
	canvas.draw_circle(c + Vector2(-r * 0.3, -r * 0.45), r * 0.14, Color(1, 1, 1, 0.9))
	# twinkling four-point stars, each on its own rhythm
	for star in [[Vector2(-1.5, -0.8), 0.0], [Vector2(1.5, -1.1), 2.1], [Vector2(0.9, -1.9), 4.2]]:
		var twinkle := maxf(0.0, sin(time * 4.0 + float(star[1])))
		if twinkle > 0.05:
			_sparkle(canvas, c + Vector2(star[0]) * r, r * 0.55 * twinkle, Color(1, 1, 1, 0.5 + 0.5 * twinkle))

## Four-pointed star (a "glint"), `radius` from the center to each tip.
static func _sparkle(canvas: CanvasItem, c: Vector2, radius: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var angle := i * TAU / 8.0 - PI / 2.0
		pts.append(c + Vector2(cos(angle), sin(angle)) * (radius if i % 2 == 0 else radius * 0.25))
	canvas.draw_colored_polygon(pts, col)

## Stand-in for the rarity gem on a ficha: a hollow, translucent diamond outline (nothing solid, nothing colored).
func _token_seal(c: Vector2, r: float, trim: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)])
	draw_colored_polygon(_grow(pts, c, 1.3), Color("#07060a"))
	draw_colored_polygon(pts, Color(0.85, 0.95, 1.0, 0.25))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(trim, 0.9), 1.0, true)

## Embossed gem: drop shadow, metal bezel, body, glossy highlight, specular.
func _gem(kind: String, c: Vector2, r: float, col: Color, t: String, tcol: Color, s: float) -> void:
	draw_gem(self, kind, c, r, col, t, tcol, s)

## Static so other UI (cost filter in the catalog) draws the exact same gem on its own canvas.
static func draw_gem(canvas: CanvasItem, kind: String, c: Vector2, r: float, col: Color, t: String, tcol: Color, s: float, outline_width := -1, tinted_rim := false) -> void:
	var pts := _shape(kind, c, r)
	var shadow_pts := _grow(pts, c, 1.18)
	for i in shadow_pts.size():
		shadow_pts[i] += Vector2(0, 2 * s)
	canvas.draw_colored_polygon(shadow_pts, Color(0, 0, 0, 0.55))
	canvas.draw_colored_polygon(_grow(pts, c, 1.16), col.darkened(0.7) if tinted_rim else UITheme.GOLD_DARK.darkened(0.3))
	canvas.draw_colored_polygon(_grow(pts, c, 1.1), col.lightened(0.08) if tinted_rim else UITheme.GOLD)
	canvas.draw_colored_polygon(pts, col.darkened(0.35))
	canvas.draw_colored_polygon(_grow(pts, c - Vector2(0, r * 0.1), 0.86), col)
	canvas.draw_colored_polygon(_grow(pts, c - Vector2(0, r * 0.55), 0.5), Color(col.lightened(0.5), 0.45))
	canvas.draw_circle(c + Vector2(-r * 0.32, -r * 0.42), r * 0.14, Color(1, 1, 1, 0.55))
	var rim := _grow(pts, c, 1.1)
	canvas.draw_polyline(rim + PackedVector2Array([rim[0]]), Color(col.lightened(0.5) if tinted_rim else UITheme.GOLD_LIGHT, 0.7), 0.9 * s, true)
	var f := UITheme.font("heavy")
	var fs := r * 1.3
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	var pos := Vector2(c.x - w / 2, c.y + fs * 0.34 - (r * 0.1 if kind == "shield" else 0.0))
	canvas.draw_string_outline(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), outline_width if outline_width >= 0 else max(3, int(fs / 4)), Color(0, 0, 0, 0.9))
	canvas.draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), tcol)

static func _shape(kind: String, c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match kind:
		"diamond":
			for p in [[0, -1.08], [1.0, 0], [0, 1.08], [-1.0, 0]]:
				pts.append(c + Vector2(p[0], p[1]) * r)
		"shield":
			for p in [[-0.9, -0.88], [0.9, -0.88], [0.92, 0.08], [0, 1.02], [-0.92, 0.08]]:
				pts.append(c + Vector2(p[0], p[1]) * r)
		_:
			for i in 28:
				var a := i * TAU / 28
				pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

# ---------------------------------------------------------------- helpers

func _rrect_pts(r: Rect2, rad: float) -> PackedVector2Array:
	rad = min(rad, min(r.size.x, r.size.y) / 2)
	var pts := PackedVector2Array()
	if _chamfer_frame and rad >= FRAME_CORNER_MIN * _face_size.x / BASE.x:
		# never cut past the middle of a side, or the outline crosses itself
		var cut := minf(rad * 2.0, min(r.size.x, r.size.y) / 2)
		pts.append_array([Vector2(r.position.x + cut, r.position.y), Vector2(r.end.x - cut, r.position.y),
			Vector2(r.end.x, r.position.y + cut), Vector2(r.end.x, r.end.y - cut),
			Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y),
			Vector2(r.position.x, r.end.y - cut), Vector2(r.position.x, r.position.y + cut)])
		return pts
	var corners := [[r.position + Vector2(rad, rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5],
		[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5]]
	for cn in corners:
		for i in 6:
			var a: float = cn[1] + PI / 2 * i / 5.0
			var point: Vector2 = cn[0] + Vector2(cos(a), sin(a)) * rad
			# a fully rounded pill makes neighbouring corners meet at the same point; repeated
			# points make the polygon impossible to fill (triangulation fails), so skip them
			if pts.is_empty() or not point.is_equal_approx(pts[pts.size() - 1]):
				pts.append(point)
	if pts.size() > 1 and pts[0].is_equal_approx(pts[pts.size() - 1]):
		pts.remove_at(pts.size() - 1)
	return pts

func _rrect_fill(r: Rect2, rad: float, col: Color) -> void:
	draw_colored_polygon(_rrect_pts(r, rad), col)

func _rrect_line(r: Rect2, rad: float, col: Color, w: float) -> void:
	var pts := _rrect_pts(r, rad)
	pts.append(pts[0])
	draw_polyline(pts, col, w, true)

## Same outline as _rrect_line but broken into dashes (dash / gap lengths in px), walked along the perimeter.
## `march` slides the dashes along the outline (px), so they can crawl around the card.
func _dashed_rrect_line(r: Rect2, rad: float, col: Color, w: float, dash: float, gap: float, march := 0.0) -> void:
	var pts := _rrect_pts(r, rad)
	pts.append(pts[0])
	var march_in_cycle := fposmod(march, dash + gap)
	var pen_down := march_in_cycle < dash
	var left_in_phase := dash - march_in_cycle if pen_down else dash + gap - march_in_cycle
	for i in pts.size() - 1:
		var from := pts[i]
		var to := pts[i + 1]
		var remaining := from.distance_to(to)
		while remaining > 0.0:
			var step: float = min(remaining, left_in_phase)
			var next := from.move_toward(to, step)
			if pen_down:
				draw_line(from, next, col, w, true)
			from = next
			remaining -= step
			left_in_phase -= step
			if left_in_phase <= 0.0:
				pen_down = not pen_down
				left_in_phase = dash if pen_down else gap

func _rrect_grad(r: Rect2, rad: float, top: Color, bot: Color) -> void:
	var pts := _rrect_pts(r, rad)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bot, clamp((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
	draw_polygon(pts, cols)

## Multi-domain frame: the body is cut by parallel diagonals into one band per domain, each band with its
## own gradient, joined by thin light seams. (Two domains = the classic half/half frame.)
func _rrect_grad_split(r: Rect2, rad: float, band_styles: Array, s: float, clip_pts := PackedVector2Array()) -> void:
	var pts := _rrect_pts(r, rad) if clip_pts.is_empty() else clip_pts
	var band_count := band_styles.size()
	var slant := r.size.x * 0.24 ## horizontal distance between the top end and the bottom end of a cut
	var big := 10.0 * r.size.x
	# cut i (between band i and band i + 1) runs from cut_top_x[i] at the top edge to cut_top_x[i] - slant at the bottom
	var cut_top_x: Array = []
	for cut_index in range(1, band_count):
		cut_top_x.append(r.position.x + r.size.x * cut_index / band_count + slant / 2.0)
	for band_index in band_count:
		var left_top := r.position.x - big if band_index == 0 else float(cut_top_x[band_index - 1])
		var right_top := r.end.x + big if band_index == band_count - 1 else float(cut_top_x[band_index])
		var left_bottom := left_top if band_index == 0 else left_top - slant
		var right_bottom := right_top if band_index == band_count - 1 else right_top - slant
		var band := PackedVector2Array([Vector2(left_top, r.position.y - 2), Vector2(right_top, r.position.y - 2),
			Vector2(right_bottom, r.end.y + 2), Vector2(left_bottom, r.end.y + 2)])
		var top := Color(band_styles[band_index]["top"])
		var bot := Color(band_styles[band_index]["bot"])
		for poly in Geometry2D.intersect_polygons(pts, band):
			var cols := PackedColorArray()
			for p in poly:
				cols.append(top.lerp(bot, clamp((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
			draw_polygon(poly, cols)
	if not clip_pts.is_empty(): # filling just a piece of the frame (a plate): no seams
		return
	for top_x in cut_top_x:
		draw_line(Vector2(top_x, r.position.y + 1.5 * s), Vector2(top_x - slant, r.end.y - 1.5 * s), Color(1, 1, 1, 0.35), 1.2 * s, true)

## Shape of the art window: a plain rectangle for units and spells, an arch (relic / stained-glass window)
## for artifacts, a round medallion (like a coin) for fichas. All of them fit inside the same rectangle,
## so the card takes the same room on the board whatever its kind.
func _art_window_pts(art: Rect2, kind: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match kind:
		"arch":
			var arch_height := art.size.y * ARCH_HEIGHT
			var half_width := art.size.x / 2
			var center_x := art.get_center().x
			var spring_y := art.position.y + arch_height # where the straight sides turn into the curve
			pts.append(Vector2(art.position.x, art.end.y))
			for i in 25:
				var angle := PI - PI * i / 24.0 # from the left side, over the top, down to the right side
				pts.append(Vector2(center_x + cos(angle) * half_width, spring_y - sin(angle) * arch_height))
			pts.append(art.end)
		"full": # champion units: the art fills the card inside its border, with the corners rounded to match the frame
			pts = _rrect_pts(art, (10.0 - FULL_ART_BORDER) * _face_size.x / BASE.x)
		"medallion":
			var radius := art.size.y / 2
			var center := art.get_center()
			for i in 48:
				var angle := TAU * i / 48.0
				pts.append(center + Vector2(cos(angle), sin(angle)) * radius)
		_:
			pts = PackedVector2Array([art.position, Vector2(art.end.x, art.position.y), art.end, Vector2(art.position.x, art.end.y)])
	return pts

## Like _vgrad, but only the part of the band that falls inside the art window gets painted.
func _window_vgrad(band: Rect2, top: Color, bot: Color) -> void:
	if band.size.x <= 0.0 or band.size.y <= 0.0:
		return
	var band_pts := PackedVector2Array([band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)])
	for poly in Geometry2D.intersect_polygons(band_pts, _art_window):
		var cols := PackedColorArray()
		for p in poly:
			cols.append(top.lerp(bot, clamp((p.y - band.position.y) / band.size.y, 0.0, 1.0)))
		draw_polygon(poly, cols)

func _vgrad(r: Rect2, top: Color, bot: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bot, bot]))

func _diamond(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)]), col)

static func _grow(pts: PackedVector2Array, c: Vector2, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p - c) * k)
	return out

## Largest whole font size (up to `fs`) at which `t` fits in `max_w`. Whole sizes only: a fractional size
## is cut to an int when drawing, so the text would silently come out smaller than what was measured.
## Each step is measured for real (not scaled linearly) so a text is never shrunk more than needed.
func _fit(font: Font, t: String, fs: float, max_w: float) -> float:
	var fit_size := int(fs)
	while fit_size > 7 and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fit_size).x > max_w:
		fit_size -= 1
	return float(fit_size)

## Text is placed on whole pixels: a glyph that lands between two pixels is smeared over both (blurry).
func _snap(p: Vector2) -> Vector2:
	return p.round()

## One panel line made of [text, color] segments joined by " · ", centered and shrunk to fit.
func _text_segments(font: Font, segs: Array, center: Vector2, fs: float, max_w: float) -> void:
	var sep := " · "
	fs = _fit(font, sep.join(segs.map(func(g): return g[0])), fs, max_w)
	var x := roundf(center.x - font.get_string_size(sep.join(segs.map(func(g): return g[0])), HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x / 2)
	var ol: int = max(2, int(fs / 5))
	for i in segs.size():
		var parts := [[sep, Color(UITheme.TEXT, 0.5)]] if i > 0 else []
		parts.append(segs[i])
		for g in parts:
			var p := _snap(Vector2(x, center.y))
			draw_string_outline(font, p, g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), ol, Color(0, 0, 0, 0.85))
			draw_string(font, p, g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), g[1])
			x += font.get_string_size(g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x

## Greedy word wrap of `t` at font size `fs` (pixels) into lines no wider than `max_w`.
func _wrap_words(font: Font, t: String, fs: int, max_w: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var cur := ""
	for w in t.split(" ", false):
		var trial: String = w if cur == "" else cur + " " + w
		if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
			lines.append(cur)
			cur = w
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	return lines

## Rules text wrapped and centered inside `box`, at the largest size (max_fs down to min_fs) that fits.
func _wrapped_text(font: Font, t: String, box: Rect2, max_fs: float, min_fs: float, col: Color) -> void:
	var fs := int(max_fs)
	var lines := _wrap_words(font, t, fs, box.size.x)
	while fs > int(min_fs):
		var widest := 0.0
		for ln in lines:
			widest = max(widest, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		# the block is one font size tall plus one leading per extra line (the last line needs no gap below)
		var block_height := fs + (lines.size() - 1) * fs * 1.08
		if block_height <= box.size.y and widest <= box.size.x:
			break
		fs -= 1
		lines = _wrap_words(font, t, fs, box.size.x)
	var lh := fs * 1.08
	var y := box.get_center().y - (lines.size() - 1) * lh / 2.0 + fs * 0.34
	# keyword names are found in the whole text (so "Escudo Mágico" split across two lines is
	# still found), then cut per line; if the wrap changed the spacing, search each line on its own
	var whole_ranges := keyword_ranges(t)
	var wrap_kept_text := " ".join(lines) == t
	var line_start := 0
	for ln in lines:
		var ranges: Array = []
		if wrap_kept_text:
			for span in whole_ranges:
				if span[1] > line_start and span[0] < line_start + ln.length():
					ranges.append([maxi(span[0] - line_start, 0), mini(span[1] - line_start, ln.length())])
		else:
			ranges = keyword_ranges(ln)
		_text_with_keywords(font, ln, ranges, Vector2(box.get_center().x, y), fs, col)
		line_start += ln.length() + 1
		y += lh

## Spell speed seal on the top edge of the art:
## steel hourglass (lento), gold bolt (rápido) or cyan double bolt (instantâneo).
const SPEED_PILL_HEIGHT := 15.0 ## seal height at card scale 1 (was 12.4: the label read too small on phones)

## The speed seal's icon (hourglass, bolt, double bolt); static so the catalog's speed filter draws the same one.
## `u` is the half-height of the icon, `s` the line-width scale.
static func draw_speed_icon(canvas: CanvasItem, ic: Vector2, u: float, speed: String, col: Color, s: float) -> void:
	var bolt := [[0.3, -1], [-0.6, 0.15], [-0.05, 0.15], [-0.3, 1], [0.6, -0.2], [0.05, -0.2]]
	match speed:
		"rapido":
			canvas.draw_colored_polygon(_unit_pts(ic, u, bolt), col)
		"instantaneo":
			for dx in [-0.5, 0.5]:
				canvas.draw_colored_polygon(_unit_pts(ic + Vector2(dx * 5.2 * s, 0), u, bolt), col)
		_:
			canvas.draw_colored_polygon(_unit_pts(ic, u, [[-0.65, -1], [0.65, -1], [0, 0]]), Color(col, 0.55))
			canvas.draw_colored_polygon(_unit_pts(ic, u, [[0, 0], [0.65, 1], [-0.65, 1]]), col)
			canvas.draw_line(ic + Vector2(-0.8, -1) * u, ic + Vector2(0.8, -1) * u, col, 1.0 * s)
			canvas.draw_line(ic + Vector2(-0.8, 1) * u, ic + Vector2(0.8, 1) * u, col, 1.0 * s)

func _speed_badge(c: Vector2, speed: String, s: float, right_aligned := false) -> void:
	var info: Array = {
		"lento": ["LENTO", Color("#a9b6c8")],
		"rapido": ["RÁPIDO", Color("#ffd27a")],
		"instantaneo": ["INSTANTÂNEO", Color("#7fe8ff")],
	}.get(speed, ["LENTO", Color("#a9b6c8")])
	var label: String = info[0]
	var col: Color = info[1]
	var f := UITheme.font("heavy")
	var icon_w := (13.0 if speed == "instantaneo" else 8.5) * s
	var pad := 4.0 * s
	var gap := 2.5 * s
	var fs := _fit(f, label, 9.5 * s, 68 * s - 2 * pad - icon_w - gap)
	var tw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	var w := 2 * pad + icon_w + gap + tw
	if right_aligned: # `c` is then the right end of the seal
		c.x -= w / 2
	var pill := Rect2(c - Vector2(w / 2, SPEED_PILL_HEIGHT / 2 * s), Vector2(w, SPEED_PILL_HEIGHT * s))
	_rrect_fill(Rect2(pill.position + Vector2(0, 1.4 * s), pill.size), 7.5 * s, Color(0, 0, 0, 0.45))
	_rrect_fill(pill, 7.5 * s, Color("#0d0b12", 0.9))
	_rrect_line(pill, 7.5 * s, Color(col, 0.95), 1.1 * s)
	var ic := Vector2(pill.position.x + pad + icon_w / 2, c.y)
	draw_speed_icon(self, ic, 5.6 * s, speed, col, s)
	_text(f, label, Vector2(pill.position.x + pad + icon_w + gap + tw / 2, c.y + fs * 0.36), fs, col.lightened(0.25))

## Like _text, but the character ranges in `keyword_spans` are drawn in KEYWORD_COL.
func _text_with_keywords(font: Font, t: String, keyword_spans: Array, center: Vector2, fs: float, col: Color) -> void:
	var pieces: Array = [] ## [text, color]
	var cursor := 0
	for span in keyword_spans:
		if span[0] > cursor:
			pieces.append([t.substr(cursor, span[0] - cursor), col])
		var word := t.substr(span[0], span[1] - span[0])
		pieces.append([word, keyword_color_for_name(word)])
		cursor = span[1]
	if cursor < t.length():
		pieces.append([t.substr(cursor), col])
	var total_width := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	var x := roundf(center.x - total_width / 2)
	for piece in pieces:
		var pos := _snap(Vector2(x, center.y))
		# thin outline: the rules panel is already dark, and a thick one smears small letters together
		draw_string_outline(font, pos, piece[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), max(1, int(fs / 7)), Color(0, 0, 0, 0.7))
		draw_string(font, pos, piece[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), piece[1])
		x += font.get_string_size(piece[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x

func _text(font: Font, t: String, center: Vector2, fs: float, col: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	var pos := _snap(Vector2(center.x - w / 2, center.y))
	draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), max(2, int(fs / 5)), Color(0, 0, 0, 0.85))
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), col)
