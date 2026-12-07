// Generates a ready-to-open Roblox Studio XML Place file (SkyGreenhouse.rbxlx)
// matching default.project.json so the project works in Studio immediately
// even before running Rojo CLI (`rojo serve` or `rojo build`).
const fs = require("fs");
const path = require("path");

const rootDir = path.join(__dirname, "..");
const projectPath = path.join(rootDir, "default.project.json");
const outPath = path.join(rootDir, "SkyGreenhouse.rbxlx");

const project = JSON.parse(fs.readFileSync(projectPath, "utf8"));

let nextReferent = 1;
function makeRef(prefix = "RBX") {
	const id = String(nextReferent++).padStart(6, "0");
	return `${prefix}${id}`;
}

function escapeXml(str) {
	return String(str)
		.replace(/&/g, "&amp;")
		.replace(/</g, "&lt;")
		.replace(/>/g, "&gt;")
		.replace(/"/g, "&quot;")
		.replace(/'/g, "&apos;");
}

function wrapCdata(str) {
	// Split any accidental ']]>' inside Luau strings safely for XML CDATA
	return "<![CDATA[" + String(str).replace(/]]>/g, "]]]]><![CDATA[>") + "]]>";
}

function detectScriptClass(filename) {
	if (filename.endsWith(".server.luau") || filename.endsWith(".server.lua")) return "Script";
	if (filename.endsWith(".client.luau") || filename.endsWith(".client.lua")) return "LocalScript";
	if (filename.endsWith(".luau") || filename.endsWith(".lua")) return "ModuleScript";
	return null;
}

function stripScriptSuffix(filename) {
	return filename
		.replace(/\.server\.luau$/, "")
		.replace(/\.client\.luau$/, "")
		.replace(/\.server\.lua$/, "")
		.replace(/\.client\.lua$/, "")
		.replace(/\.luau$/, "")
		.replace(/\.lua$/, "");
}

function renderScriptItem(name, className, source, indent) {
	const ref = makeRef("SCR");
	const pad = "\t".repeat(indent);
	return [
		`${pad}<Item class="${className}" referent="${ref}">`,
		`${pad}\t<Properties>`,
		`${pad}\t\t<string name="Name">${escapeXml(name)}</string>`,
		`${pad}\t\t<ProtectedString name="Source">${wrapCdata(source)}</ProtectedString>`,
		`${pad}\t</Properties>`,
		`${pad}</Item>`,
	].join("\n");
}

function renderDirectory(dirPath, containerName, indent) {
	const ref = makeRef("FLD");
	const pad = "\t".repeat(indent);
	const childrenXml = [];
	const entries = fs.readdirSync(dirPath, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name));
	for (const entry of entries) {
		const full = path.join(dirPath, entry.name);
		if (entry.isDirectory()) {
			childrenXml.push(renderDirectory(full, entry.name, indent + 1));
		} else {
			const cls = detectScriptClass(entry.name);
			if (cls) {
				const src = fs.readFileSync(full, "utf8");
				childrenXml.push(renderScriptItem(stripScriptSuffix(entry.name), cls, src, indent + 1));
			}
		}
	}
	return [
		`${pad}<Item class="Folder" referent="${ref}">`,
		`${pad}\t<Properties>`,
		`${pad}\t\t<string name="Name">${escapeXml(containerName)}</string>`,
		`${pad}\t</Properties>`,
		...childrenXml,
		`${pad}</Item>`,
	].join("\n");
}

function renderTreeNode(name, node, indent) {
	const pad = "\t".repeat(indent);
	if (typeof node.$path === "string") {
		const targetPath = path.join(rootDir, node.$path);
		const stat = fs.statSync(targetPath);
		if (stat.isDirectory()) {
			return renderDirectory(targetPath, name, indent);
		}
		const cls = detectScriptClass(targetPath) || node.$className || "ModuleScript";
		const src = fs.readFileSync(targetPath, "utf8");
		return renderScriptItem(name, cls, src, indent);
	}

	const cls = node.$className || "Folder";
	const ref = makeRef("SVC");
	const lines = [
		`${pad}<Item class="${escapeXml(cls)}" referent="${ref}">`,
		`${pad}\t<Properties>`,
		`${pad}\t\t<string name="Name">${escapeXml(name)}</string>`,
		`${pad}\t</Properties>`,
	];

	for (const [childName, childNode] of Object.entries(node)) {
		if (childName.startsWith("$") || !childNode || typeof childNode !== "object") continue;
		lines.push(renderTreeNode(childName, childNode, indent + 1));
	}

	lines.push(`${pad}</Item>`);
	return lines.join("\n");
}

function renderDefaultLightingAndWorkspace() {
	const wsRef = makeRef("WKS");
	const bpRef = makeRef("PRT");
	const camRef = makeRef("CAM");
	const lightRef = makeRef("LGT");
	const skyRef = makeRef("SKY");

	return [
		`\t<Item class="Workspace" referent="${wsRef}">`,
		`\t\t<Properties>`,
		`\t\t\t<string name="Name">Workspace</string>`,
		`\t\t\t<Ref name="CurrentCamera">${camRef}</Ref>`,
		`\t\t</Properties>`,
		`\t\t<Item class="Camera" referent="${camRef}">`,
		`\t\t\t<Properties>`,
		`\t\t\t\t<string name="Name">Camera</string>`,
		`\t\t\t\t<CoordinateFrame name="CFrame">`,
		`\t\t\t\t\t<X>0</X><Y>72</Y><Z>-145</Z>`,
		`\t\t\t\t\t<R00>-1</R00><R01>0</R01><R02>0</R02>`,
		`\t\t\t\t\t<R10>0</R10><R11>0.94</R11><R12>0.34</R12>`,
		`\t\t\t\t\t<R20>0</R20><R21>0.34</R21><R22>-0.94</R22>`,
		`\t\t\t\t</CoordinateFrame>`,
		`\t\t\t</Properties>`,
		`\t\t</Item>`,
		`\t\t<Item class="Part" referent="${bpRef}">`,
		`\t\t\t<Properties>`,
		`\t\t\t\t<string name="Name">CloudSeaFloor</string>`,
		`\t\t\t\t<bool name="Anchored">true</bool>`,
		`\t\t\t\t<bool name="Locked">true</bool>`,
		`\t\t\t\t<Color3uint8 name="Color3uint8">4290042620</Color3uint8>`,
		`\t\t\t\t<Vector3 name="size"><X>1024</X><Y>8</Y><Z>1024</Z></Vector3>`,
		`\t\t\t\t<CoordinateFrame name="CFrame">`,
		`\t\t\t\t\t<X>0</X><Y>-20</Y><Z>0</Z>`,
		`\t\t\t\t\t<R00>1</R00><R01>0</R01><R02>0</R02>`,
		`\t\t\t\t\t<R10>0</R10><R11>1</R11><R12>0</R12>`,
		`\t\t\t\t\t<R20>0</R20><R21>0</R21><R22>1</R22>`,
		`\t\t\t\t</CoordinateFrame>`,
		`\t\t\t</Properties>`,
		`\t\t</Item>`,
		`\t</Item>`,
		`\t<Item class="Lighting" referent="${lightRef}">`,
		`\t\t<Properties>`,
		`\t\t\t<string name="Name">Lighting</string>`,
		`\t\t\t<float name="Brightness">2.75</float>`,
		`\t\t\t<float name="ClockTime">14</float>`,
		`\t\t\t<bool name="GlobalShadows">true</bool>`,
		`\t\t\t<token name="Technology">2</token>`,
		`\t\t</Properties>`,
		`\t\t<Item class="Sky" referent="${skyRef}">`,
		`\t\t\t<Properties>`,
		`\t\t\t\t<string name="Name">Sky</string>`,
		`\t\t\t</Properties>`,
		`\t\t</Item>`,
		`\t</Item>`,
	].join("\n");
}

const rootTree = project.tree || {};
const serviceXml = [renderDefaultLightingAndWorkspace()];
for (const [serviceName, node] of Object.entries(rootTree)) {
	if (serviceName.startsWith("$") || !node || typeof node !== "object") continue;
	serviceXml.push(renderTreeNode(serviceName, node, 1));
}

const xml = [
	`<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">`,
	`\t<External>null</External>`,
	`\t<External>nil</External>`,
	...serviceXml,
	`</roblox>`,
].join("\n");

fs.writeFileSync(outPath, xml, "utf8");
console.log("Built " + path.relative(rootDir, outPath) + " cleanly (" + xml.length + " bytes).");
