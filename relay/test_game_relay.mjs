const base = process.argv[2] ?? "ws://127.0.0.1:8787";
const pick = (n, set) => Array.from({ length: n }, () => set[Math.floor(Math.random() * set.length)]).join("");
const code = pick(8, "ABCDEFGHJKMNPQRSTUVWXYZ23456789");
const key = pick(32, "0123456789abcdef");
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failures = 0;
const check = (ok, what) => { console.log((ok ? "ok   " : "FAIL ") + what); if (!ok) failures++; };

function open(path) {
	return new Promise((resolve) => {
		const ws = new WebSocket(base + path);
		ws.got = [];
		ws.closed = false;
		ws.onmessage = (e) => ws.got.push(JSON.parse(e.data));
		ws.onclose = () => { ws.closed = true; };
		ws.onopen = () => resolve(ws);
		ws.onerror = () => resolve(null);
	});
}
const events = (ws) => ws.got.filter((m) => m.type === "relay").map((m) => m.event);

const orphan = await open(`/g/${code}`);
await sleep(400);
check(orphan && events(orphan).includes("no_host"), "a joiner with no host is told so");

const host = await open(`/g/${code}?host=${key}`);
check(host !== null, "the host connects");
check((await open(`/g/${code}?host=${"f".repeat(32)}`)) === null, "someone else cannot take over a code");
check((await open(`/g/ABC`)) === null, "a malformed code is refused");

const player = await open(`/g/${code}`);
await sleep(400);
check(events(host).includes("peer_joined"), "the host is told a player joined");

host.send(JSON.stringify({ type: "hello", state: { turn: 1 } }));
await sleep(300);
check(player.got.some((m) => m.type === "hello" && m.state.turn === 1), "host messages reach the player untouched");
player.send(JSON.stringify({ type: "intent", action: { type: "end_turn" } }));
await sleep(300);
check(host.got.some((m) => m.type === "intent" && m.action.type === "end_turn"), "player messages reach the host untouched");

const third = await open(`/g/${code}`);
await sleep(400);
check(third && events(third).includes("full"), "a third player is told the game is full");
check(!events(player).includes("full"), "the real player is unaffected");

player.close();
await sleep(400);
check(events(host).includes("peer_left"), "the host is told the player left");

const again = await open(`/g/${code}`);
await sleep(400);
check(events(host).filter((e) => e === "peer_joined").length === 2, "a returning player is announced again");

host.close();
await sleep(400);
check(events(again).includes("host_gone"), "the player is told the host left");

const flood = await open(`/g/${pick(8, "ABCDEFGHJKMNPQRSTUVWXYZ23456789")}?host=${key}`);
for (let i = 0; i < 80; i++) flood.send("{}");
await sleep(500);
check(flood.closed, "a flood closes the sender");

for (const ws of [orphan, again, third]) ws?.close();
console.log(failures === 0 ? "game relay: all checks passed" : `game relay: ${failures} FAILED`);
process.exit(failures === 0 ? 0 : 1);
