// Runs against tools/serve_web.js; retries while its Godot child starts.
const fs = require("node:fs");
const path = require("node:path");
const port = Number(process.argv[2]) || 18074;
const project = fs.readFileSync(path.join(__dirname, "..", "project.godot"), "utf8");
const version = project.match(/config\/version="([^"]+)"/)[1];
const deck = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "data/decks/prebuilt/raizes_do_trovao.json"), "utf8"));
const deadline = Date.now() + 10000;
let finished = false;
const timeout = setTimeout(() => {
	console.error("FAIL WebSocket /ws proxy timed out");
	process.exit(1);
}, 12000);
function attempt() {
	const socket = new WebSocket(`ws://127.0.0.1:${port}/ws`);
	socket.addEventListener("open", () => socket.send(JSON.stringify({ t: "create", protocol: 1, version, deck })));
	socket.addEventListener("message", event => {
		const message = JSON.parse(event.data);
		if (message.t === "room" && /^[ABCDEFGHJKMNPQRSTUVWXYZ]{4}$/.test(message.code)) {
			finished = true;
			clearTimeout(timeout);
			console.log("PASS WebSocket /ws proxy created an authoritative room");
			socket.close();
			process.exit(0);
		} else if (message.t === "error") {
			console.error("FAIL " + message.msg);
			process.exit(1);
		}
	});
	socket.addEventListener("error", () => {});
	socket.addEventListener("close", () => {
		if (!finished && Date.now() < deadline) setTimeout(attempt, 200);
	});
}
attempt();
