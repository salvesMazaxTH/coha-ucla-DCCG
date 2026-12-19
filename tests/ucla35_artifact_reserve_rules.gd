extends SceneTree

const Rules := preload("res://scripts/ucla35/artifact_reserve_rules.gd")
const Picker := preload("res://scripts/ucla35/formation_revive_hud.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
var failures := 0
var selections := []
var inspections := []

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	failures += int(not ok)

func run() -> void:
	var artifact := CardDB.card(Rules.OSSUARY)
	var grave := ["lobo_de_tapete", "revivente_eterno", "bola_de_fogo", "revivente_eterno", "voltexz", Rules.OSSUARY]
	var destroyed := {0: true, 1: true, 2: true, 3: true, 5: true}
	var std := Rules.revival_choices(grave, destroyed, false)
	var formation := Rules.revival_choices(grave, destroyed, true)
	ck(Opening.is_playable(Rules.OSSUARY) and Opening.is_elite(Rules.OSSUARY), "Ossuario released into Trevas deck pool as an elite")
	ck(artifact.cost == 5 and artifact.durability == 4 and artifact.ucla35_artifact_death_mill == 1 and artifact.ucla35_artifact_reanimate.cost == 4, "artifact carries adapted costs, durability and trigger")
	ck(std.map(func(c): return c.index) == [3, 1], "standard selects only tied highest-cost actually destroyed units")
	ck(formation.map(func(c): return c.index) == [4, 3, 1, 0], "formation shows all unit entries including a milled card, not spells/artifacts")
	ck(artifact.text.contains("maior custo") and Rules.formation_definition(artifact, true).text.contains("Cemitério") and artifact.text.contains("maior custo"), "formation wording differs without changing catalog")
	var slot := Vector3i(0, 3, 0)
	ck(Rules.can_place({}, artifact, slot) and not Rules.can_place({slot: {"definition": artifact}}, artifact, slot) and not Rules.can_place({}, artifact, Vector3i(0, 0, 0)), "artifact occupies an empty reserve slot, never a battle slot")
	var ui := Picker.new()
	root.add_child(ui)
	ui.choice_requested.connect(func(index: int): selections.append(index))
	ui.card_inspected.connect(func(id: String): inspections.append(id))
	ui.present(formation)
	ck(ui.visible and ui._list.get_child_count() == 4, "only eligible creatures shown in Formation picker")
	ui._choose(2)
	ui._list.get_child(0).get_child(1).pressed.emit()
	ui._list.get_child(1).get_child(0).pressed.emit()
	ui._choose(1)
	ck(inspections == ["voltexz"] and selections == [3], "inspect is non-mutating and exact grave index submits only once")
	ui.dismiss()
	ui.present(formation)
	ui._cancel.pressed.emit()
	ck(selections == [3, -1], "choice can be cancelled without selecting a grave card")
	ui.queue_free()
	await process_frame
	quit(failures)
