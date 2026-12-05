extends PanelContainer
## Moldura única que a Pilha e a Crônica disputam. Com a Pilha vazia só a Crônica aparece (sem seletor);
## com ações planejadas surge o seletor segmentado e cada aba troca de página com uma transição curta.
## A Pilha é reconstruída a cada renderização; a Crônica é persistente e só é reparentada.

signal view_changed(view: int)

const UI := preload("res://scripts/ui/ui_theme.gd")
const Tabs := preload("res://scripts/ui/dock_tabs.gd")

const VIEW_PILHA := 0
const VIEW_CRONICA := 1
const WIDTH := 252.0
const SWAP_SECONDS := 0.26
const SLIDE := 14.0

var view := VIEW_CRONICA

var _tabs: Control
var _stage: Control
var _pages: Array = [null, null]
var _swap_tween: Tween


func _init() -> void:
	custom_minimum_size.x = WIDTH
	var style := UI.box(Color(0.035, 0.03, 0.055, 0.9), 10, Color(UI.GOLD, 0.34), 1, 8)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	add_child(body)
	_tabs = Tabs.new()
	_tabs.selected_changed.connect(_on_tab_selected)
	body.add_child(_tabs)
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	body.add_child(_stage)


## `pilha_page` pode ser null quando a Pilha está vazia (a aba some). `animate_in` faz a página inicial
## entrar com a transição (usado quando a vista efetiva mudou desde a renderização anterior).
func setup(pilha_page: Control, chronicle_page: Control, pilha_count: int, initial_view: int, animate_in: bool) -> void:
	_pages = [pilha_page, chronicle_page]
	for page in _pages:
		if page == null:
			continue
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.visible = false
		_stage.add_child(page)
	var has_pilha := pilha_page != null and pilha_count > 0
	view = initial_view if has_pilha else VIEW_CRONICA
	_tabs.setup(has_pilha, view, pilha_count)
	_pages[view].visible = true
	if _pages[view].has_method("reveal"):
		_pages[view].reveal()
	if animate_in:
		_play_enter(_pages[view], 1.0)


func pilha_visible() -> bool:
	return view == VIEW_PILHA and _pages[VIEW_PILHA] != null


func _on_tab_selected(index: int) -> void:
	set_view(index)
	view_changed.emit(index)


func set_view(index: int) -> void:
	if index == view or _pages[index] == null:
		return
	var leaving: Control = _pages[view]
	var entering: Control = _pages[index]
	var direction := 1.0 if index > view else -1.0
	view = index
	_tabs.select(index)
	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()
		for page in _pages:
			if page != null:
				_settle(page)
	entering.visible = true
	if entering.has_method("reveal"):
		entering.reveal()
	_play_enter(entering, direction)
	_swap_tween = create_tween().set_parallel(true)
	_swap_tween.tween_property(leaving, "modulate:a", 0.0, SWAP_SECONDS * 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_swap_tween.tween_property(leaving, "position:x", -direction * SLIDE, SWAP_SECONDS * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_swap_tween.chain().tween_callback(_hide_leaving.bind(leaving))


func _hide_leaving(page: Control) -> void:
	if page != _pages[view]:
		page.visible = false
	_settle(page)


func _settle(page: Control) -> void:
	page.modulate.a = 1.0
	page.position.x = 0.0


## A página que entra chega do lado oposto ao do deslize de saída, com desaceleração forte.
func _play_enter(page: Control, direction: float) -> void:
	page.modulate.a = 0.0
	page.position.x = direction * SLIDE
	var enter := create_tween().set_parallel(true)
	enter.tween_property(page, "modulate:a", 1.0, SWAP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).set_delay(SWAP_SECONDS * 0.3)
	enter.tween_property(page, "position:x", 0.0, SWAP_SECONDS + 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT).set_delay(SWAP_SECONDS * 0.3)
