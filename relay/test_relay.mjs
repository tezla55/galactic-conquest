const base = process.argv[2] ?? "ws://127.0.0.1:8787";
const code = Array.from({ length: 8 }, () => "ABCDEFGHJKMNPQRSTUVWXYZ23456789"[Math.floor(Math.random() * 31)]).join("");
const key = Array.from({ length: 32 }, () => "0123456789abcdef"[Math.floor(Math.random() * 16)]).join("");
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failures = 0;
const check = (ok, what) => { console.log((ok ? "ok   " : "FAIL ") + what); if (!ok) failures++; };

function open(path) {
	return new Promise((resolve) => {
		const ws = new WebSocket(base + path);
		ws.got = [];
		ws.onmessage = (e) => ws.got.push(JSON.parse(e.data));
		ws.onopen = () => resolve(ws);
		ws.onerror = () => resolve(null);
	});
}

const early = await open(`/r/${code}`);
await sleep(500);
check(early && early.got[0]?.type === "waiting", "a spectator before the host is told to wait");

const host = await open(`/r/${code}?host=${key}`);
check(host !== null, "the host connects");
await sleep(500);
check(host.got.some((m) => m.type === "watchers" && m.count === 1), "the host is told how many watch");

host.send(JSON.stringify({ type: "view", view: { turn: 1 } }));
await sleep(700);
check(early.got.at(-1)?.view?.turn === 1, "an update reaches a connected spectator");

const late = await open(`/r/${code}`);
await sleep(500);
check(late.got[0]?.view?.turn === 1, "a late spectator gets the latest view at once");

late.send(JSON.stringify({ type: "view", view: { turn: 999 } }));
await sleep(700);
check(early.got.at(-1)?.view?.turn === 1, "a spectator cannot publish");

const thief = await open(`/r/${code}?host=${"f".repeat(32)}`);
check(thief === null, "someone else cannot take over a code as host");
check((await open(`/r/${code}?host=nothex`)) === null, "a malformed host key is refused");
check((await open(`/r/abc`)) === null, "a malformed code is refused");

host.send("x".repeat(20000));
await sleep(500);
check(host.readyState !== 1, "an oversized message closes the sender");

for (const ws of [early, late, host]) ws?.close();
console.log(failures === 0 ? "relay: all checks passed" : `relay: ${failures} FAILED`);
process.exit(failures === 0 ? 0 : 1);
