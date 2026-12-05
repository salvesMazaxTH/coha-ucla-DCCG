const fs = require("node:fs");
const crypto = require("node:crypto");
const path = require("node:path");
const root = path.join(__dirname, "..");
const keys = path.join(root, ".release-keys");
const privatePath = path.join(keys, "updates.pem");
const publicPath = path.join(root, "scripts/net/ucla3_updates_public.pem");
if (process.argv[2] === "init") {
  fs.mkdirSync(keys, { recursive: true });
  if (!fs.existsSync(privatePath)) {
    if (fs.existsSync(publicPath)) throw new Error("Restaure a chave privada original de atualizações.");
    const pair = crypto.generateKeyPairSync("rsa", { modulusLength: 3072 });
    fs.writeFileSync(privatePath, pair.privateKey.export({type: "pkcs8", format: "pem"}), {flag: "wx", mode: 0o600});
  }
  const publicKey = crypto.createPublicKey(fs.readFileSync(privatePath)).export({type: "spki", format: "pem"});
  if (fs.existsSync(publicPath) && fs.readFileSync(publicPath, "utf8").trim() !== publicKey.trim()) {
    throw new Error("A chave privada não corresponde à chave pública do jogo.");
  }
  fs.writeFileSync(publicPath, publicKey);
} else {
  const manifestPath = path.join(root, "build/update/update.json");
  const apkPath = path.join(root, "build/android/ucla3.apk");
  const info = JSON.parse(fs.readFileSync(manifestPath));
  const hash = crypto.createHash("sha256");
  (async () => {
    for await (const chunk of fs.createReadStream(apkPath)) hash.update(chunk);
    info.apk_sha256 = hash.digest("hex");
    info.package = "com.csa.ucla3";
    info.minimum_apk = process.env.UCLA3_MINIMUM_APK || "0.1";
    const payload = Buffer.from(JSON.stringify(info));
    const signature = crypto.sign("sha256", payload, fs.readFileSync(privatePath));
    fs.writeFileSync(manifestPath, JSON.stringify({payload: payload.toString("base64"), signature: signature.toString("base64")}));
  })().catch(error => { console.error(error.message); process.exitCode = 1; });
}
