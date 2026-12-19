extends SceneTree
const Store := preload("res://scripts/ucla35/native_deck_store.gd")
const Decks := preload("res://data/ucla35/prebuilts.json")

class FakeStore extends Store:
	var person := "alice"
	var rejected := false
	var generation_id := 0
	var records := {"alice":[],"bob":[]}
	var request_paths: Array[String] = []
	func is_cloud() -> bool:
		return not person.is_empty()
	func _identity() -> String:
		return person
	func _ready() -> void:
		_on_auth35({})
	func use(user: String) -> void:
		person = user
		_on_auth35({})
	func _request_35(method: HTTPClient.Method, path: String, payload := {}) -> Dictionary:
		var owner := person
		request_paths.append(path)
		await get_tree().process_frame
		if rejected:
			return {"ok":false,"error":"Teste: nuvem indisponível"}
		var rows: Array = records[owner]
		if method == HTTPClient.METHOD_GET:
			return {"ok":true,"data":rows.duplicate(true)}
		if method == HTTPClient.METHOD_POST:
			generation_id += 1
			var row := {"id":"row-%d" % generation_id,"name":payload.name,"content":payload.content,
				"created_at":"%04d" % generation_id,"updated_at":"%04d" % generation_id}
			rows.append(row)
			return {"ok":true,"data":[row]}
		var id := path.get_slice("id=eq.",1).get_slice("&",0)
		for row in rows:
			if row.id == id:
				if method == HTTPClient.METHOD_DELETE:
					rows.erase(row)
				else:
					row.merge(payload,true)
				return {"ok":true,"data":[row]}
		return {"ok":true,"data":[]}

var failures := 0
func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, note: String) -> void:
	print(("PASS " if ok else "FAIL ") + note)
	if not ok:
		failures += 1

func settled(store: FakeStore) -> void:
	for i in 60:
		await process_frame
		if store.cloud_status != "loading" and not store.busy:
			return

func run() -> void:
	var store := FakeStore.new()
	store.local_path = "user://test_ucla35_cloud_%s.json" % str(Time.get_ticks_usec())
	root.add_child(store)
	await settled(store)
	var deck: Dictionary = Decks.data.farol
	var cards := {}
	for id in deck.cards:
		cards[id] = 1
	var error_log: Array[String] = []
	store.failed.connect(func(error): error_log.append(error))
	ck(store.is_cloud() and store.list().is_empty() and store.deck_limit() == 24 and store.cloud_status == "ready","new owner sees empty separate list and 24-slot quota")
	await store.save_deck("","Alice", "",cards,"first deck","",deck.domains)
	ck(store.list().size() == 1 and store.list()[0].id.begins_with(Store.CLOUD_PREFIX) and store.list()[0].cloud,"save targets authenticated 3.5 cloud")
	var alice_deck: String = store.list()[0].id
	await store.save_deck(alice_deck,"Alice revised","",cards,"","",deck.domains)
	ck(store.list()[0].name == "Alice revised","owner can edit same deck")
	await store.save_deck("","Bad","",cards,"","",[deck.domains[0],deck.domains[0]])
	ck(not error_log.is_empty() and store.list().size() == 1,"duplicate domains rejected before request")
	store.use("bob")
	ck(store.list().is_empty(),"switching accounts immediately hides old decks")
	await settled(store)
	await store.save_deck(alice_deck,"cross","",cards,"","",deck.domains)
	ck(store.list().is_empty() and store.records.alice[0].name == "Alice revised","client cannot mutate a deck from old account")
	await store.save_deck("","Bob","",cards,"","",deck.domains)
	ck(store.list().size() == 1 and store.list()[0].name == "Bob","same backend stores an independent list for a second account")
	store.use("")
	ck(not store.is_cloud() and store.list().is_empty(),"sign-out restores existing local-only storage")
	await store.save_deck("","Local draft","",{},"","",[])
	ck(store.list().size() == 1 and not store.list()[0].cloud,"guest draft stays on device")
	store.use("alice")
	store.rejected = true
	await settled(store)
	await store.save_deck("","No shadow copy","",cards,"","",deck.domains)
	ck(store.cloud_status == "error" and store.local_decks().size() == 1,"failed cloud load never falls back to a silent local write")
	store.rejected = false
	await store.refresh_cloud()
	ck(store.list()[0].name == "Alice revised","refresh restores the original owner, not Bob")
	await store.import_local_decks()
	ck(store.list().size() == 2 and store.local_decks().size() == 1,"explicit copy archives 3.5 draft in cloud without destroying local original")
	await store.import_local_decks()
	ck(store.list().size() == 2,"identical local copy is not imported twice")
	await store.delete_deck(alice_deck)
	ck(store.list().size() == 1 and store.list()[0].name == "Local draft" and store.records.bob.size() == 1,"deleting only affects selected deck for current account")
	ck(store.request_paths.all(func(path): return path.begins_with(Store.TABLE)),"no requests to UCLA 1 deck tables")
	ck(store.pending_local_imports().is_empty(), "copied local ID stops generating the prompt")
	store.use("bob")
	await settled(store)
	ck(store.pending_local_imports().size() == 1, "another account retains its own device prompt")
	var before_dismiss := store.request_paths.size()
	store.dismiss_local_imports()
	ck(store.pending_local_imports().is_empty() and store.local_decks().size() == 1 and store.request_paths.size() == before_dismiss, "dismiss hides the prompt without a cloud request or deleting the local deck")
	var path := store.local_path
	var receipts := store._import_receipt_path()
	var records := store.records.duplicate(true)
	store.free()
	store = FakeStore.new()
	store.local_path = path
	store.records = records
	store.person = "bob"
	root.add_child(store)
	await settled(store)
	ck(store.pending_local_imports().is_empty(),"dismiss stays hidden in a new store instance")
	DirAccess.remove_absolute(receipts)
	store.use("alice")
	await settled(store)
	ck(store.pending_local_imports().is_empty() and FileAccess.file_exists(receipts),"legacy exact cloud copy is recognized and recorded without new POST")
	DirAccess.remove_absolute(receipts)
	DirAccess.remove_absolute(store.local_path)
	store.queue_free()
	await process_frame
	quit(failures)
