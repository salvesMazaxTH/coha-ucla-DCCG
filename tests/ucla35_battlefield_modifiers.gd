extends SceneTree
const Mods := preload("res://scripts/ucla35/battlefield_modifiers.gd")
var failures := 0
func _initialize() -> void:
	var center := Vector3i(0,0,2)
	var left := Vector3i(0,0,1)
	var right := Vector3i(0,0,3)
	var edge := Vector3i(0,0,0)
	var enemy := Vector3i(1,0,0)
	var reserve := Vector3i(0,3,0)
	var board := {center:unit(3),left:unit(2),right:unit(2),edge:unit(2),enemy:unit(5,4),reserve:unit(8)}
	ck(Mods.power_bonus(board,center,["center_neighbors",""])==2, "center counts two adjacent allies")
	ck(Mods.power_bonus(board,left,["center_neighbors",""])==0, "noncentral allies gain nothing")
	ck(Mods.power_bonus(board,reserve,["exactly_two",""])==0, "reserve is never a battlefield")
	ck(Mods.power_bonus(board,edge,["ready_edges",""])==1, "ready edge gains Power")
	board[edge].live["exhausted"]=true
	board[enemy].live["summoning_sick"]=true
	ck(Mods.power_bonus(board,edge,["ready_edges",""])==0 and Mods.power_bonus(board,enemy,["ready_edges",""])==0, "exhausted or newborn edges do not gain Power")
	board.erase(edge)
	board.erase(right)
	ck(Mods.power_bonus(board,center,["exactly_two",""])==1 and Mods.power_bonus(board,left,["exactly_two",""])==1 and Mods.power_bonus(board,enemy,["exactly_two",""])==0, "only exactly two allies gain Power")
	board[right]=unit(4,2)
	ck(Mods.power_bonus(board,left,["exactly_two",""])==0, "third ally disables the bonus")
	var before := board.duplicate(true)
	var totals := [[7,1],[0,0]]
	Mods.ignore_lowest(totals,board,["ignore_lowest",""])
	ck(totals==[[5,0],[0,0]], "omits one weakest per side including tied weakest")
	ck(board==before, "scoring omission never changes board")
	ck(Mods.crossing_allowed(edge,["one_way_bridge",""]) and not Mods.crossing_allowed(Vector3i(0,1,0),["one_way_bridge",""]) and not Mods.crossing_allowed(reserve,["one_way_bridge",""]), "bridge is one way and excludes reserve")
	ck(Mods.move_cost(edge,["edge_toll",""])==1 and Mods.move_cost(center,["edge_toll",""])==0 and Mods.move_cost(reserve,["edge_toll",""])==0, "only moving to front edge adds cost")
	ck(Mods.free_retreat(center,reserve,["free_retreat",""],[false,true]) and not Mods.free_retreat(center,reserve,["free_retreat",""],[true,false]) and not Mods.free_retreat(center,Vector3i(0,1,2),["free_retreat",""],[false,false]), "first standard retreat is per side and only towards reserve")
	ck(Mods.spell_discount(0,enemy,["spell_discount",""])==1 and Mods.spell_discount(0,center,["spell_discount",""])==0 and Mods.spell_discount(0,-1,["spell_discount",""])==0, "discount only affects targeted enemy spells")
	quit(failures)
func unit(power: int, damage := 0) -> Dictionary:
	return {"power":power,"damage":damage,"live":{}}
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
