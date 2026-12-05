// Serves the Godot Web export from build/web. UCLA 3 currently has no standalone match_server.gd.
// Usage: node tools/serve_web.js [port] (default 8060)
const fs = require("node:fs");
const http = require("node:http");
const https = require("node:https");
const os = require("node:os");
const path = require("node:path");
const zlib = require("node:zlib");

const root = path.resolve(__dirname, "..", "build", "web");
const port = Number(process.argv[2]) || 8060;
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
