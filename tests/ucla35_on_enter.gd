extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const ACOLYTE := "acolito_do_canto_baixo"
var failures := 0

func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func visible_text(node: Node) -> String:
	var result := ""
	if node is RichTextLabel:
		result = node.get_parsed_text()
	elif node is Label:
		result = node.text
	for child in node.get_children():
		result += "\n" + visible_text(child)
	return result
func run() -> void:
	var data := CardDB.card(ACOLYTE)
	ck(data.cost==1 and data.power==1 and data.keywords.is_empty() and data.text.is_empty() and not data.has("ucla35_on_enter"), "Acolyte stays a plain cost-one Power-one creature")
	ck(not CardDB.data().keywords.has("provocacao") and not CardDB.data().keywords.has("armadura"), "both retired from 3.5 glossary")
	var view := Stage.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.farol.cards,Decks.data.farol.domains,Decks.data.brasa.cards,Decks.data.brasa.domains,0,222)
	view._opening._players[0].hand = [ACOLYTE]
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	view.open_card_overlay(ACOLYTE)
	var overlay := visible_text(view._card_overlay)
	ck(overlay.contains(data.name) and not overlay.to_lower().contains("armadura") and not overlay.to_lower().contains("provocação"), "live 3.5 overlay omits the two legacy rules")
	var fighter: Control = view._card_overlay.find_child("UCLA35InspectFace",true,false)
	ck(is_instance_valid(fighter) and fighter._medals.card_data.keywords.is_empty(), "live card face has no legacy keyword medal")
	view.close_card_overlay()
	var reserve := Vector3i(0,3,0)
	var ally := Vector3i(0,3,1)
	view.set_card_at(ally.x,ally.y,ally.z,CardDB.card("sineiro_sem_pressa"),2,{"armor_total":4})
	ck(view._play_local_card(0,0,reserve) and view._pending_enter_target.is_empty(), "Acolyte enters without a legacy target prompt")
	var hit: Dictionary = view._deal_local_effect_damage(1,ally,1)
	ck(hit.damage==1 and view._combat_board[ally].damage==1, "legacy armor cannot absorb live damage")
	view.queue_free()
	await process_frame
	quit(failures)
