// Loaded by SupabaseAuth.gd only in the Godot Web export. Supabase's browser
// client owns OAuth PKCE, refresh, and its persistent browser session.
(() => {
	const MATCH_HISTORY_BASE_COLUMNS = "deck_key,result,created_at";
	const MATCH_HISTORY_COLUMNS = MATCH_HISTORY_BASE_COLUMNS + ",leader_id,deck_cards,deck_domains,card_plays";
	const bridge = {
		sdkReady: false,
		client: null,
		matchAccessToken: "",
		statsRefreshing: false,
		// session_checked turns true once Supabase has looked for a saved session (or failed to load),
		// so the game knows whether to show the entry screen or go straight to the menu.
		deckRevisions: { decks: 0, commander_decks: 0, grand_commander_decks: 0, small_grand_commander_decks: 0 },
		state: { ready: false, session_checked: false, signed_in: false, user: {}, profile: {}, decks: [], commander_decks: [], grand_commander_decks: [], small_grand_commander_decks: [], deck_stats: [], stats_status: "guest", error: "", action: {} },
		configure(url, key) {
			if (!this.sdkReady || this.client) return;
			this.client = window.supabaseCreateClient(url, key, {
				auth: { autoRefreshToken: true, persistSession: true, detectSessionInUrl: false, flowType: "pkce" }
			});
			this.state.ready = true;
			this.client.auth.onAuthStateChange((event, session) => {
				if ((session?.user?.id || "") !== (this.state.user.id || "")) {
					this.state.decks = [];
					this.state.commander_decks = [];
					this.state.grand_commander_decks = [];
					this.state.small_grand_commander_decks = [];
					this.state.deck_stats = [];
					this.state.stats_status = session ? "loading" : "guest";
				}
				this.matchAccessToken = session?.access_token || "";
				if (event === "INITIAL_SESSION") this.state.session_checked = true;
				this.state.signed_in = !!session;
				this.state.user = session?.user ? {
					id: session.user.id,
					email: session.user.email || "",
					metadata: session.user.user_metadata || {}
				} : {};
				this.state.error = "";
				if (session && (event === "SIGNED_IN" || event === "INITIAL_SESSION" || event === "TOKEN_REFRESHED")) {
					setTimeout(() => { void bridge.refreshAccountData(); }, 0);
				} else if (!session) {
					this.state.profile = {};
					this.state.decks = [];
					this.state.commander_decks = [];
					this.state.grand_commander_decks = [];
					this.state.small_grand_commander_decks = [];
					this.state.deck_stats = [];
					this.state.stats_status = "guest";
					this.state.match_history = [];
					this.state.history_status = "idle";
				}
			});
			void this.completeOAuthCallback();
		},
		async completeOAuthCallback() {
			const callbackUrl = new URL(window.location.href);
			const code = callbackUrl.searchParams.get("code");
			const authError = callbackUrl.searchParams.get("error_description") || callbackUrl.searchParams.get("error");
			if (!code && !authError) return;

			// Godot's Web export reloads the whole page on the OAuth round-trip. Exchange the
			// PKCE code explicitly after Supabase has restored the verifier from browser storage.
			try {
				await this.client.auth.initialize();
				if (authError) {
					callbackUrl.searchParams.delete("error");
					callbackUrl.searchParams.delete("error_description");
					callbackUrl.searchParams.delete("error_code");
					callbackUrl.searchParams.delete("state");
					window.history.replaceState(window.history.state, "", callbackUrl.pathname + callbackUrl.search + callbackUrl.hash);
					this.state.error = "Login Google falhou: " + authError;
					this.state.session_checked = true;
					return;
				}
				callbackUrl.searchParams.delete("code");
				callbackUrl.searchParams.delete("state");
				window.history.replaceState(window.history.state, "", callbackUrl.pathname + callbackUrl.search + callbackUrl.hash);
				const { error } = await this.client.auth.exchangeCodeForSession(code);
				if (error) throw error;
			} catch (error) {
				this.state.error = "Login Google falhou: " + (error?.message || String(error));
				this.state.session_checked = true;
			}
		},
		async signInGoogle() {
			if (!this.client) { this.state.error = "A conexão com Supabase ainda está iniciando."; return; }
			const callbackUrl = new URL(window.location.href);
			callbackUrl.search = "";
			callbackUrl.hash = "";
			const { error } = await this.client.auth.signInWithOAuth({
				provider: "google",
				options: { redirectTo: callbackUrl.toString() }
			});
			if (error) this.state.error = error.message;
		},
		async signOut() {
			if (!this.client) return;
			const { error } = await this.client.auth.signOut();
			if (error) this.state.error = error.message;
		},
		async refreshAccountData() {
			if (!this.client || !this.state.signed_in) return;
			const userId = this.state.user.id;
			this.state.stats_status = "loading";
			const revisions = { ...this.deckRevisions };
			const [profileResult, decksResult, statsResult, commanderResult, grandCommanderResult, smallGrandCommanderResult] = await Promise.all([
				this.client.from("profiles").select("id,username,display_name").single(),
				this.client.from("decks").select("id,name,content,created_at,updated_at").order("updated_at", { ascending: false }),
				this.client.from("deck_match_stats").select("deck_key,games,wins,losses,draws").order("deck_key"),
				this.client.from("commander_decks").select("id,name,content,created_at,updated_at").order("updated_at", { ascending: false }),
				this.client.from("grand_commander_decks").select("id,name,content,created_at,updated_at").order("updated_at", { ascending: false }),
				this.client.from("small_grand_commander_decks").select("id,name,content,created_at,updated_at").order("updated_at", { ascending: false })
			]);
			if (!this.state.signed_in || this.state.user.id !== userId) return;
			if (profileResult.error) this.state.error = profileResult.error.message;
			else this.state.profile = profileResult.data || {};
			if (decksResult.error) this.state.error = decksResult.error.message;
			else if (revisions.decks === this.deckRevisions.decks) this.state.decks = decksResult.data || [];
			if (!commanderResult.error && revisions.commander_decks === this.deckRevisions.commander_decks) this.state.commander_decks = commanderResult.data || [];
			if (!grandCommanderResult.error && revisions.grand_commander_decks === this.deckRevisions.grand_commander_decks) this.state.grand_commander_decks = grandCommanderResult.data || [];
			if (!smallGrandCommanderResult.error && revisions.small_grand_commander_decks === this.deckRevisions.small_grand_commander_decks) this.state.small_grand_commander_decks = smallGrandCommanderResult.data || [];
			if (statsResult.error) {
				this.state.deck_stats = [];
				this.state.stats_status = "error";
				this.state.error = "Não foi possível carregar as estatísticas: " + statsResult.error.message;
			} else {
				this.state.deck_stats = statsResult.data || [];
				this.state.stats_status = "ready";
				if (this.state.error.startsWith("Não foi possível carregar as estatísticas:")) this.state.error = "";
			}
		},
		async refreshDeckStats() {
			if (!this.client || !this.state.signed_in || this.statsRefreshing) return;
			this.statsRefreshing = true;
			const userId = this.state.user.id;
			try {
				const result = await this.client.from("deck_match_stats").select("deck_key,games,wins,losses,draws").order("deck_key");
				if (!this.state.signed_in || this.state.user.id !== userId) return;
				if (result.error) {
					this.state.deck_stats = [];
					this.state.stats_status = "error";
					this.state.error = "Não foi possível carregar as estatísticas: " + result.error.message;
				} else {
					this.state.deck_stats = result.data || [];
					this.state.stats_status = "ready";
					if (this.state.error.startsWith("Não foi possível carregar as estatísticas:")) this.state.error = "";
				}
			} catch (error) {
				if (this.state.signed_in && this.state.user.id === userId) {
					this.state.deck_stats = [];
					this.state.stats_status = "error";
					this.state.error = "Não foi possível carregar as estatísticas: " + error.message;
				}
			} finally {
				this.statsRefreshing = false;
			}
		},
		// Every online match of this account, newest first, for the profile screen.
		async loadMatchHistory() {
			if (!this.client || !this.state.signed_in) return;
			const userId = this.state.user.id;
			this.state.history_status = "loading";
			try {
				let result = await this.client.from("deck_match_results").select(MATCH_HISTORY_COLUMNS).order("created_at", { ascending: false });
				// before the profile migration runs, only the original columns exist
				if (result.error) result = await this.client.from("deck_match_results").select(MATCH_HISTORY_BASE_COLUMNS).order("created_at", { ascending: false });
				if (!this.state.signed_in || this.state.user.id !== userId) return;
				if (result.error) {
					this.state.match_history = [];
					this.state.history_status = "error";
				} else {
					this.state.match_history = result.data || [];
					this.state.history_status = "ready";
				}
			} catch (error) {
				if (this.state.signed_in && this.state.user.id === userId) {
					this.state.match_history = [];
					this.state.history_status = "error";
				}
			}
		},
		async saveDeck(id, name, content, format = "standard") {
			if (!this.client || !this.state.signed_in) return this.finishAction("save_deck", null, "Entre com Google para salvar decks.", format);
			const userId = this.state.user.id;
			const table = ["commander", "grand_commander", "small_grand_commander"].includes(format) ? format + "_decks" : "decks";
			try {
				const db = this.client.from(table);
				const { data, error } = await (id
					? db.update({ name, content }).eq("id", id)
					: db.insert({ name, content, user_id: userId })).select().single();
				if (!this.state.signed_in || this.state.user.id !== userId) throw new Error("A conta mudou durante a operação.");
				if (!error && data) {
					this.deckRevisions[table]++;
					this.state[table] = [...this.state[table].filter(row => row.id !== data.id), data];
				}
				this.finishAction("save_deck", data, error?.message || "", format);
			} catch (error) {
				this.finishAction("save_deck", null, error.message, format);
			}
		},
		async deleteDeck(id, format = "standard") {
			if (!this.client || !this.state.signed_in) return this.finishAction("delete_deck", null, "Entre com Google para gerenciar decks.", format);
			const userId = this.state.user.id;
			const table = ["commander", "grand_commander", "small_grand_commander"].includes(format) ? format + "_decks" : "decks";
			try {
				const { error } = await this.client.from(table).delete().eq("id", id);
				if (!this.state.signed_in || this.state.user.id !== userId) throw new Error("A conta mudou durante a operação.");
				if (!error) {
					this.deckRevisions[table]++;
					this.state[table] = this.state[table].filter(row => row.id !== id);
				}
				this.finishAction("delete_deck", { id }, error?.message || "", format);
			} catch (error) {
				this.finishAction("delete_deck", null, error.message, format);
			}
		},
		async updateProfile(username, displayName) {
			if (!this.client || !this.state.signed_in) return this.finishAction("update_profile", null, "Entre com Google para editar o perfil.");
			const { data, error } = await this.client.from("profiles").update({ username, display_name: displayName }).eq("id", this.state.user.id).select().single();
			this.finishAction("update_profile", data, error?.message || "");
			if (!error) await this.refreshAccountData();
		},
		finishAction(kind, data, error, format = "standard") {
			this.state.action = { id: (this.state.action.id || 0) + 1, kind, data: data || {}, error, format };
			if (error) this.state.error = error;
		},
		getStateJson() { return JSON.stringify(this.state); }
	};
	window.CSAAuthBridge = bridge;
	import("https://esm.sh/@supabase/supabase-js@2")
		.then(({ createClient }) => { window.supabaseCreateClient = createClient; bridge.sdkReady = true; })
		.catch((error) => {
			bridge.state.error = "Não foi possível carregar o cliente Supabase: " + error.message;
			bridge.state.session_checked = true;
		});
})();
