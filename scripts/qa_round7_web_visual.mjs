#!/usr/bin/env node
/**
 * Round 7 visual QA screenshots (web) at text scales 1.0 / 1.25 / 1.5.
 */
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(__dirname, "..");
const webDir = path.resolve(process.argv[2] || path.join(root, "web"));
const outDir = path.join(root, "docs/qa/web");
const port = Number(process.argv[3] || 8777);

fs.mkdirSync(outDir, { recursive: true });

const mime = {
	".html": "text/html",
	".js": "text/javascript",
	".wasm": "application/wasm",
	".data": "application/octet-stream",
};

const server = http.createServer((req, res) => {
	let urlPath = decodeURIComponent(req.url.split("?")[0]);
	if (urlPath === "/") urlPath = "/index.html";
	const filePath = path.join(webDir, urlPath);
	if (!filePath.startsWith(webDir) || !fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
		res.writeHead(404);
		res.end("not found");
		return;
	}
	const ext = path.extname(filePath);
	res.writeHead(200, {
		"Content-Type": mime[ext] || "application/octet-stream",
		"Cross-Origin-Opener-Policy": "same-origin",
		"Cross-Origin-Embedder-Policy": "require-corp",
	});
	fs.createReadStream(filePath).pipe(res);
});

await new Promise((resolve) => server.listen(port, "127.0.0.1", resolve));
const baseUrl = `http://127.0.0.1:${port}/index.html`;

const SAVE_B64 = fs.readFileSync(path.join(root, "save_autotest.bin")).toString("base64");
const INTRO_PREFS_B64 = "ZmxhbTgBAQ=="; // magic flam8 + seen=1 + tutorial_seen=1

function settingsJson(scale) {
	return JSON.stringify({
		mute: false,
		text_scale: scale,
		reduced_motion: true,
		serve_hold_both: false,
		gamepad_enabled: false,
		music_volume: 0.8,
		sfx_volume: 0.8,
	});
}

const scales = [1.0, 1.25, 1.5];
const browser = await chromium.launch({ headless: true });
const page = await browser.newPage();

for (const scale of scales) {
	await page.goto(baseUrl, { waitUntil: "networkidle", timeout: 120000 });
	await page.evaluate(
		({ settings, intro, saveB64 }) => {
			localStorage.setItem("fivek:settings_v1", settings);
			localStorage.setItem("fivek:intro_prefs", intro);
			if (saveB64) {
				localStorage.setItem("fivek:save_fivek.bin", saveB64);
			}
		},
		{ settings: settingsJson(scale), intro: INTRO_PREFS_B64, saveB64: SAVE_B64 },
	);
	await page.reload({ waitUntil: "networkidle" });
	await page.waitForFunction(() => typeof Module !== "undefined" && Module.canvas, null, {
		timeout: 120000,
	});
	const canvas = page.locator("canvas").first();
	await canvas.focus();
	await page.waitForTimeout(800);
	await page.keyboard.press("Enter");
	await page.waitForTimeout(1200);
	await page.screenshot({ path: path.join(outDir, `disclaimer_scale_${scale}.png`) });
	await page.keyboard.press("Enter");
	await page.waitForTimeout(1400);
	await page.screenshot({ path: path.join(outDir, `title_scale_${scale}.png`) });

	const box = await canvas.boundingBox();
	if (box) {
		await page.mouse.click(box.x + box.width * 0.5, box.y + box.height * 0.72);
		await page.waitForTimeout(400);
		await page.screenshot({ path: path.join(outDir, `settings_scale_${scale}.png`) });
		await page.keyboard.press("Escape");
		await page.waitForTimeout(300);
		await page.mouse.click(box.x + box.width * 0.5, box.y + box.height * 0.55);
		await page.waitForTimeout(500);
		await page.screenshot({ path: path.join(outDir, `tutorial_scale_${scale}.png`) });
	}
}

const logs = [];
page.on("console", (msg) => logs.push(msg.text()));
await page.goto(baseUrl, { waitUntil: "networkidle", timeout: 120000 });
await page.waitForFunction(() => typeof Module !== "undefined" && Module.canvas, null, {
	timeout: 120000,
});
await page.waitForTimeout(1500);
const warnings = logs.filter((t) => /warn/i.test(t));
fs.writeFileSync(
	path.join(outDir, "console_on_load.txt"),
	`warnings=${warnings.length}\n${warnings.slice(0, 80).join("\n")}\n`,
);

await browser.close();
server.close();
console.log(`Web QA shots in ${outDir}`);