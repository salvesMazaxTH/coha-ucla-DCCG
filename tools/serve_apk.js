// UCLA 3.5 Android distribution on the home Wi-Fi. The browser route remains for first installs only.
"use strict";
const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const { createHash } = require("node:crypto");
const { pipeline } = require("node:stream");

const dir = path.resolve(process.env.UCLA35_APK_DIR || path.join(__dirname, "..", "build", "android"));
const apkPath = path.join(dir, "ucla35.apk");
const manifestPath = path.join(dir, "ucla35.update.json");
const packageName = "com.csa.ucla35";
const versionName = (code) => Math.floor(code / 100) + "." + (code % 100);

const validLabel = (label) => typeof label === "string" && /^(0|[1-9][0-9]{0,3})\.(0|[1-9][0-9]?)$/.test(label);

async function writeManifest(code, label) {
	if (!Number.isSafeInteger(code) || code < 1 || code > 100000) throw new Error("Invalid Android version code.");
	if (!validLabel(label)) throw new Error("Invalid Android display version.");
	const apk = await fs.promises.open(apkPath, "r");
	try {
		const before = await apk.stat();
		const hash = createHash("sha256");
		for await (const chunk of apk.createReadStream({ autoClose: false })) hash.update(chunk);
		const after = await fs.promises.stat(apkPath);
		if (before.size !== after.size || before.mtimeMs !== after.mtimeMs || before.ino !== after.ino) {
			throw new Error("The APK changed while generating update metadata.");
		}
		const record = {
			package: packageName, version_code: code, version: versionName(code), display_version: label,
			bytes: before.size, sha256: hash.digest("hex"), mtime_ms: before.mtimeMs,
		};
		const temporary = manifestPath + "." + process.pid + ".tmp";
		await fs.promises.writeFile(temporary, JSON.stringify(record) + "\n", { flag: "wx" });
		await fs.promises.rename(temporary, manifestPath);
		console.log("Update metadata ready: " + record.display_version + " (" + record.bytes + " bytes)");
	} finally {
		await apk.close();
	}
}

async function readManifest(stat) {
	try {
		const m = JSON.parse(await fs.promises.readFile(manifestPath, "utf8"));
		if (m.package !== packageName || m.bytes !== stat.size || m.mtime_ms !== stat.mtimeMs ||
			!Number.isSafeInteger(m.version_code) || m.version_code < 1 || m.version_code > 100000 ||
			m.version !== versionName(m.version_code) || !/^[a-f0-9]{64}$/.test(m.sha256) ||
			(m.display_version !== undefined && !validLabel(m.display_version))) return null;
		return { package: m.package, version_code: m.version_code, version: m.version, display_version: m.display_version ?? m.version, bytes: m.bytes, sha256: m.sha256 };
	} catch {
		return null;
	}
}

function send(response, status, body, type = "text/plain; charset=utf-8") {
	response.writeHead(status, { "Content-Type": type, "Cache-Control": "no-store" });
	response.end(body);
}

async function serve(request, response) {
	if (request.method !== "GET" && request.method !== "HEAD") return send(response, 405, "Método não suportado.");
	const url = new URL(request.url, "http://127.0.0.1");
	if (url.pathname === "/") {
		return send(response, 200, '<meta name="viewport" content="width=device-width"><a style="font-size:40px" href="/ucla35.apk">Baixar UCLA 3.5 para Android</a>', "text/html; charset=utf-8");
	}
	if (url.pathname !== "/ucla35.apk" && url.pathname !== "/update.json") return send(response, 404, "Não encontrado.");
	const apk = await fs.promises.open(apkPath, "r").catch(() => null);
	if (!apk) return send(response, 503, "APK ainda não foi publicado.");
	let streaming = false;
	try {
		const stat = await apk.stat();
		const manifest = await readManifest(stat);
		if (url.pathname === "/update.json") {
			return manifest ? send(response, 200, JSON.stringify(manifest), "application/json") :
				send(response, 503, "Dados da versão ausentes ou desatualizados.");
		}
		const wanted = url.searchParams.get("sha256");
		if (wanted !== null && (!manifest || manifest.sha256 !== wanted)) {
			return send(response, 409, "O APK mudou. Consulte a versão novamente.");
		}
		response.writeHead(200, {
			"Content-Type": "application/vnd.android.package-archive",
			"Content-Length": stat.size,
			"Content-Disposition": "attachment; filename=ucla35.apk",
			"Cache-Control": "no-store",
		});
		if (request.method === "HEAD") return response.end();
		const stream = apk.createReadStream();
		streaming = true;
		pipeline(stream, response, () => {});
	} finally {
		if (!streaming) await apk.close();
	}
}

if (process.argv[2] === "--manifest") {
	writeManifest(Number(process.argv[3]), process.argv[4] ?? versionName(Number(process.argv[3]))).catch((err) => { console.error(err.message); process.exitCode = 1; });
} else {
	const port = Number(process.argv[2] || 8071);
	http.createServer((req, res) => {
		serve(req, res).catch(() => {
			if (!res.headersSent) send(res, 500, "Falha ao abrir a atualização.");
			else res.destroy();
		});
	}).listen(port, "0.0.0.0", () => console.log("APK em http://<IP do PC>:" + port));
}
