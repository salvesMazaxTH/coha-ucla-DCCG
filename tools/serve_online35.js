"use strict";
const https = require("node:https"), fs = require("node:fs"), net = require("node:net"), path = require("node:path");
const port = Number(process.argv[2]) || 8062;
const matchPort = Number(process.env.UCLA35_MATCH_PORT) || 8063;
const key = fs.readFileSync(process.env.UCLA35_TLS_KEY || path.join(__dirname,"cert","key.pem"));
const cert = fs.readFileSync(process.env.UCLA35_TLS_CERT || path.join(__dirname,"cert","cert.pem"));
const server = https.createServer({key,cert}, (req,res) => {
	if (req.method !== "GET" || req.url !== "/health35") { res.writeHead(404); res.end(); return; }
	const socket = net.connect(matchPort,"127.0.0.1",() => { socket.destroy(); res.writeHead(200); res.end("UCLA 3.5 online"); });
	socket.on("error",() => { if (!res.headersSent) { res.writeHead(503); res.end("Partidas indisponíveis"); } });
	socket.setTimeout(1500,() => socket.destroy(new Error("Match server timeout")));
});
server.on("upgrade",(req,socket,head) => {
	if (req.method !== "GET" || req.url !== "/ws35" || req.headers.upgrade?.toLowerCase() !== "websocket") { socket.destroy(); return; }
	const upstream = net.connect(matchPort,"127.0.0.1",() => {
		let raw = "GET / HTTP/" + req.httpVersion + "\r\n";
		for (let i=0;i<req.rawHeaders.length;i+=2) raw += req.rawHeaders[i] + ": " + req.rawHeaders[i+1] + "\r\n";
		upstream.write(raw + "\r\n");
		if (head.length) upstream.write(head);
		socket.pipe(upstream).pipe(socket);
	});
	upstream.on("error",() => socket.destroy());
	socket.on("error",() => upstream.destroy());
	socket.on("close",() => upstream.destroy());
	upstream.on("close",() => socket.destroy());
});
server.listen(port,process.env.UCLA35_BIND_HOST || "0.0.0.0",() => console.log("UCLA 3.5 LAN TLS :%d/ws35",port));
