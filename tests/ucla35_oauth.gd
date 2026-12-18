extends SceneTree

class FakeAuth extends SupabaseDesktopAuth:
	var requests: Array = []
	var saves := 0
	func _save_session_file() -> void:
		saves += 1
	func _session_file() -> String:
		return "user://ucla35_oauth_test_unused_session.dat"
	func _send(method: HTTPClient.Method, path: String, body = null, _extra_headers: Array = []) -> Dictionary:
		requests.append({"method": method, "path": path, "body": body})
		await get_tree().process_frame
		if path == "/auth/v1/token?grant_type=pkce":
			return {"ok": true, "data":{"access_token":"fake", "refresh_token":"fake", "user":{"id":"shared-user","user_metadata":{"full_name":"Test User"}}}}
		if path.begins_with("/rest/v1/profiles?"):
			return {"ok":true, "data":{"id":"shared-user", "username":"shared-profile"}}
		return {"ok":true, "data":{}}

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	failures += 0 if ok else 1

func run() -> void:
	var prod := SupabaseDesktopAuth.new()
	prod.setup("https://example.invalid", "test", true)
	ck(prod._redirect_url(false) == "http://127.0.0.1:54323/auth/ucla35/callback", "desktop redirects to its own loopback path and port")
	ck(prod._redirect_url(true) == "com.csa.ucla35://auth/callback", "Android redirects to its own package")
	ck(prod._session_file() == "user://ucla35_supabase_session.dat", "session file isolated")
	var verifier := "a".repeat(64)
	var login := prod._login_url(prod._redirect_url(true), verifier)
	ck(login.contains("provider=google") and login.contains("code_challenge_method=s256") and not login.contains(verifier), "authorize URL sends the challenge, never the verifier")
	ck(prod._android_callback_query("com.csa.ucla35://auth/callback?code=example").get("code") == "example", "right callback parsed")
	ck(prod._android_callback_query("com.csa.cardgame://auth/callback?code=example").is_empty() and prod._android_callback_query("com.csa.ucla35://auth/other?code=example").is_empty() and prod._android_callback_query("com.csa.ucla35://auth/callback?code=x#access_token=y").is_empty(), "foreign path/scheme and fragment rejected")
	prod.free()
	var auth := FakeAuth.new()
	auth.setup("https://example.invalid", "test", true)
	root.add_child(auth)
	auth._finish_oauth_query({"code":"unsolicited"})
	ck(auth.requests.is_empty(), "unsolicited callback cannot start exchange")
	auth._code_verifier = verifier
	auth._finish_oauth_query({"code":"example"})
	auth._finish_oauth_query({"code":"replayed"})
	for i in 6:
		await process_frame
	ck(auth.requests.size() == 2 and auth.requests[0].body == {"auth_code":"example", "code_verifier":verifier}, "one PKCE exchange; replay rejected")
	ck(auth.state.signed_in and auth.state.user.id == "shared-user" and auth.state.profile.get("id") == "shared-user" and auth.saves == 1, "uses shared identity and isolated persistence")
	ck(auth.requests.size() == 2 and auth.requests[1].path.begins_with("/rest/v1/profiles?") and auth.state.decks.is_empty(), "only profile is fetched; no UCLA 1 decks or stats")
	auth.sign_out()
	ck(not auth.state.signed_in and auth.requests.back().path == "/auth/v1/logout?scope=local", "logout does not terminate other UCLA sessions")
	await process_frame
	auth.queue_free()
	await process_frame
	quit(failures)
