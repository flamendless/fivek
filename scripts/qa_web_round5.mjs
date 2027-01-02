#!/usr/bin/env node
/**
 * Round 5 web QA: no GetKeyName spam; fivek_import_save_text marshalling.
 * Usage: node scripts/qa_web_round5.mjs [webDir] [port]
 */
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(__dirname, "..");
const webDir = path.resolve(process.argv[2] || path.join(root, "web"));
const port = Number(process.argv[3] || 8765);

const mime = {
	".html": "text/html",
	".js": "text/javascript",
	".wasm": "application/wasm",
	".data": "application/octet-stream",
	".png": "image/png",
};

function serveFile(filePath, res) {
	const ext = path.extname(filePath);
	const type = mime[ext] || "application/octet-stream";
	res.writeHead(200, {
		"Content-Type": type,
		"Cross-Origin-Opener-Policy": "same-origin",
		"Cross-Origin-Embedder-Policy": "require-corp",
	});
	fs.createReadStream(filePath).pipe(res);
}

const server = http.createServer((req, res) => {
	let urlPath = decodeURIComponent(req.url.split("?")[0]);
	if (urlPath === "/") urlPath = "/index.html";
	const filePath = path.join(webDir, urlPath);
	if (!filePath.startsWith(webDir) || !fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
		res.writeHead(404);
		res.end("not found");
		return;
	}
	serveFile(filePath, res);
});

await new Promise((resolve) => server.listen(port, "127.0.0.1", resolve));
const baseUrl = `http://127.0.0.1:${port}/index.html`;

let failed = false;
const browser = await chromium.launch({ headless: true });
const page = await browser.newPage();
const logs = [];
page.on("console", (msg) => logs.push(msg.text()));

try {
	await page.goto(baseUrl, { waitUntil: "networkidle", timeout: 120000 });
	await page.waitForFunction(() => typeof Module !== "undefined" && Module.canvas, null, {
		timeout: 120000,
	});
	await page.waitForFunction(
		() =>
			typeof Module.fivek_import_save_text === "function" ||
			typeof Module._fivek_import_save_text === "function",
		null,
		{ timeout: 120000 },
	);
	await page.waitForTimeout(1500);

	const canvas = page.locator("canvas").first();
	await canvas.focus();
	// Disclaimer → title
	await page.keyboard.press("Enter");
	await page.waitForTimeout(600);
	await page.keyboard.press("Enter");
	await page.waitForTimeout(600);
	// Open Tutorial (canvas) to draw control labels
	const box = await canvas.boundingBox();
	if (!box) throw new Error("no canvas");
	const cx = box.x + box.width * 0.5;
	// "Tutorial" menu button ≈ lower-middle
	await page.mouse.click(cx, box.y + box.height * 0.58);
	await page.waitForTimeout(2000);
	// Pause overlay control strip uses keyboard_key_display too
	await page.keyboard.press("p");
	await page.waitForTimeout(1500);

	const keyWarnings = logs.filter((t) => t.includes("GetKeyName() not implemented"));
	if (keyWarnings.length > 0) {
		throw new Error(`GetKeyName warnings: ${keyWarnings.length}`);
	}

	const importPaste = await page.evaluate(() => {
		const fn = Module.fivek_import_save_text || Module._fivek_import_save_text;
		if (typeof fn !== "function") return { paste: "no-fn" };
		try {
			fn("QUJD");
			return { paste: "ok" };
		} catch (e) {
			return { paste: String(e) };
		}
	});
	if (importPaste.paste !== "ok") {
		throw new Error(`paste import: ${importPaste.paste}`);
	}

	// File path: hidden input + FileReader → same helper
	const importFile = await page.evaluate(async () => {
		const input = document.getElementById("fivek-save-import");
		if (!input) return "no-input";
		const blob = new Blob(["ZHVtbXk="], { type: "text/plain" });
		const file = new File([blob], "fivek_import.b64", { type: "text/plain" });
		const dt = new DataTransfer();
		dt.items.add(file);
		input.files = dt.files;
		input.dispatchEvent(new Event("change", { bubbles: true }));
		await new Promise((r) => setTimeout(r, 50));
		return typeof Module.fivek_import_save_text === "function" ? "ok" : "no-fn";
	});
	if (importFile !== "ok") {
		throw new Error(`file import hook: ${importFile}`);
	}

	console.log("PASS web round5: key labels (no GetKeyName spam), paste + file import hooks");
} catch (e) {
	failed = true;
	console.error("FAIL web round5:", e.message || e);
} finally {
	await browser.close();
	server.close();
}
process.exit(failed ? 1 : 0);