// Applies IDs from monetization.config.json into GameConfig.luau,
// validates all Luau files, and regenerates SkyGreenhouse.rbxlx.
const fs = require("fs");
const path = require("path");
const { execSync } = require("child_process");

const rootDir = path.join(__dirname, "..");
const cfgPath = path.join(rootDir, "monetization.config.json");
const luauPath = path.join(rootDir, "src", "ReplicatedStorage", "Config", "GameConfig.luau");

const cfg = JSON.parse(fs.readFileSync(cfgPath, "utf8"));
let luau = fs.readFileSync(luauPath, "utf8");

function replaceKeyId(src, key, id) {
	const numeric = Math.max(0, Math.floor(Number(id) || 0));
	const re = new RegExp(`(${key}\\s*=\\s*\\{[\\s\\S]*?productId\\s*=\\s*)\\d+`, "m");
	if (!re.test(src)) {
		throw new Error("Could not find productId block for " + key);
	}
	return src.replace(re, `$1${numeric}`);
}

for (const [key, entry] of Object.entries(cfg.passes || {})) {
	luau = replaceKeyId(luau, key, entry.productId);
}
for (const [key, entry] of Object.entries(cfg.products || {})) {
	luau = replaceKeyId(luau, key, entry.productId);
}

const privId = Math.max(0, Math.floor(Number(cfg.privateServerPassId) || 0));
luau = luau.replace(/(privateServerPassId\s*=\s*)\d+/, `$1${privId}`);

const grpId = Math.max(0, Math.floor(Number(cfg.groupId) || 0));
luau = luau.replace(/(GameConfig\.Group\s*=\s*\{\s*groupId\s*=\s*)\d+/, `$1${grpId}`);

fs.writeFileSync(luauPath, luau, "utf8");
console.log("Synced IDs from monetization.config.json into GameConfig.luau");

execSync("node scripts/check-luau.js", { cwd: rootDir, stdio: "inherit" });
execSync("node scripts/build-rbxlx.js", { cwd: rootDir, stdio: "inherit" });
