// Serves the Web export and proxies /ws to the authoritative UCLA 3 match server.
// Usage: node tools/serve_web.js [port] (default 8060)
const fs = require("node:fs");
const http = require("node:http");
const https = require("node:https");
const os = require("node:os");
const path = require("node:path");
const zlib = require("node:zlib");
const net = require("node:net");
const { spawn } = require("node:child_process");

const root = path.resolve(__dirname, "..", "build", "web");
const port = Number(process.argv[2]) || 8060;
const matchPort = Number(process.env.UCLA3_MATCH_PORT) || 8072;
let matchProcess;
const godotCandidates = [
	process.env.GODOT_EXE,
	path.join(os.homedir(), "tools", "godot", "Godot_v4.7.2-stable_win64_console.exe"),
	path.join(process.env.LOCALAPPDATA || "", "Microsoft", "WinGet", "Packages", "GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe", "Godot_v4.7.2-stable_win64_console.exe"),
];
const godot = godotCandidates.find(file => file && fs.existsSync(file)) || "godot";
const probe = net.createConnection({ host: "127.0.0.1", port: matchPort });
probe.once("connect", () => probe.end()); // Reuse a server already started by the desktop launcher.
probe.once("error", () => {
	matchProcess = spawn(godot, ["--headless", "--path", path.resolve(__dirname, ".."), "--script", "scripts/net/match_server.gd", "--", String(matchPort)], { stdio: "inherit", windowsHide: true });
	matchProcess.on("error", error => console.error("Servidor de partidas: " + error.message));
});
process.on("exit", () => { if (matchProcess) matchProcess.kill(); });
process.on("SIGINT", () => process.exit(0));
process.on("SIGTERM", () => process.exit(0));
const certDir = path.join(__dirname, "cert");
const keyPath = path.join(certDir, "key.pem");
const certPath = path.join(certDir, "cert.pem");
const mimeTypes = {
	".css": "text/css; charset=utf-8",
	".html": "text/html; charset=utf-8",
	".ico": "image/x-icon",
	".js": "text/javascript; charset=utf-8",
	".json": "application/json; charset=utf-8",
	".pck": "application/octet-stream",
	".png": "image/png",
	".svg": "image/svg+xml",
	".wasm": "application/wasm",
	".webp": "image/webp",
};
const compressible = new Set([".css", ".html", ".js", ".json"]);
const hasCertificate = fs.existsSync(keyPath) && fs.existsSync(certPath);

function sendFile(request, response) {
	let pathname;
	try {
		pathname = decodeURIComponent(new URL(request.url, "http://localhost").pathname);
	} catch {
		response.writeHead(400).end("Bad request");
		return;
	}
	if (pathname === "/") pathname = "/index.html";
	const filePath = path.resolve(root, `.${pathname}`);
	const relative = path.relative(root, filePath);
	if (relative.startsWith("..") || path.isAbsolute(relative)) {
		response.writeHead(403).end("Forbidden");
		return;
	}
	fs.stat(filePath, (error, stat) => {
		if (error || !stat.isFile()) {
			response.writeHead(404).end("Arquivo nao encontrado no build Web.");
			return;
		}
		const extension = path.extname(filePath).toLowerCase();
		const etag = `W/"${stat.size}-${stat.mtimeMs}"`;
		const headers = {
			"Cache-Control": "no-cache",
			"Content-Type": mimeTypes[extension] || "application/octet-stream",
			ETag: etag,
			Vary: "Accept-Encoding",
		};
		const useGzip = compressible.has(extension) && /\bgzip\b/.test(request.headers["accept-encoding"] || "");
		if (useGzip) headers["Content-Encoding"] = "gzip";
		if (request.headers["if-none-match"] === etag) {
			response.writeHead(304, headers).end();
			return;
		}
		if (request.method === "HEAD") {
			response.writeHead(200, { ...headers, "Content-Length": stat.size }).end();
			return;
		}
		response.writeHead(200, headers);
		const source = fs.createReadStream(filePath);
		if (useGzip) {
			source.pipe(zlib.createGzip()).pipe(response);
		} else {
			source.pipe(response);
		}
	});
}

const handler = (request, response) => {
	if (request.method !== "GET" && request.method !== "HEAD") {
		response.writeHead(405, { Allow: "GET, HEAD" }).end();
		return;
	}
	sendFile(request, response);
};
const server = hasCertificate
	? https.createServer({ key: fs.readFileSync(keyPath), cert: fs.readFileSync(certPath) }, handler)
	: http.createServer(handler);

server.on("upgrade", (request, socket, head) => {
	if (request.url.split("?")[0] !== "/ws") {
		socket.destroy();
		return;
	}
	const upstream = net.createConnection({ host: "127.0.0.1", port: matchPort });
	upstream.on("error", () => socket.destroy());
	socket.on("error", () => upstream.destroy());
	socket.on("close", () => upstream.destroy());
	upstream.on("close", () => socket.destroy());
	upstream.once("connect", () => {
		let headers = `${request.method} ${request.url} HTTP/${request.httpVersion}\r\n`;
		for (let i = 0; i < request.rawHeaders.length; i += 2) headers += `${request.rawHeaders[i]}: ${request.rawHeaders[i + 1]}\r\n`;
		upstream.write(headers + "\r\n");
		if (head.length) upstream.write(head);
		socket.pipe(upstream).pipe(socket);
	});
});

server.on("error", (error) => {
	if (error.code === "EADDRINUSE") {
		console.error(`A porta ${port} ja esta em uso. Feche o servidor que a ocupa e tente de novo.`);
	} else {
		console.error(error.message);
	}
	process.exitCode = 1;
});
server.listen(port, "0.0.0.0", () => {
	const protocol = hasCertificate ? "https" : "http";
	console.log(`Servindo UCLA 3 Web em ${protocol}://localhost:${port}`);
	for (const interfaces of Object.values(os.networkInterfaces())) {
		for (const network of interfaces || []) {
			if ((network.family === "IPv4" || network.family === 4) && !network.internal) {
				console.log(`  Rede local: ${protocol}://${network.address}:${port}`);
			}
		}
	}
});
