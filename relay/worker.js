const CODE = /^[A-Z0-9]{8}$/;
const KEY = /^[a-f0-9]{32}$/;
const MAX_BYTES = 16 * 1024;
const MAX_SPECTATORS = 32;
const MIN_PUBLISH_MS = 250;
const FORGET_AFTER_MS = 24 * 60 * 60 * 1000;

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		const match = url.pathname.match(/^\/([rg])\/([A-Z0-9]+)$/);
		if (!match || !CODE.test(match[2])) return new Response("Galactic Conquest relay", { status: 404 });
		if (request.headers.get("Upgrade") !== "websocket") return new Response("expected a websocket", { status: 426 });
		const rooms = match[1] === "g" ? env.GAMES : env.ROOMS;
		return rooms.get(rooms.idFromName(match[2])).fetch(request);
	},
};

export class Room {
	constructor(ctx) {
		this.ctx = ctx;
		this.lastPublish = 0;
	}

	async fetch(request) {
		const key = new URL(request.url).searchParams.get("host");
		const isHost = key !== null;
		if (isHost) {
			if (!KEY.test(key)) return new Response("bad host key", { status: 403 });
			const owner = await this.ctx.storage.get("key");
			if (owner !== undefined && owner !== key) return new Response("code already in use", { status: 403 });
			if (owner === undefined) await this.ctx.storage.put("key", key);
			for (const old of this.ctx.getWebSockets("host")) old.close(1000, "replaced");
		} else if (this.ctx.getWebSockets("spectator").length >= MAX_SPECTATORS) {
			return new Response("room full", { status: 429 });
		}

		const [client, server] = Object.values(new WebSocketPair());
		this.ctx.acceptWebSocket(server, [isHost ? "host" : "spectator"]);
		await this.ctx.storage.setAlarm(Date.now() + FORGET_AFTER_MS);
		if (!isHost) {
			const view = await this.ctx.storage.get("view");
			server.send(view ?? JSON.stringify({ type: "waiting" }));
		}
		this.announce();
		return new Response(null, { status: 101, webSocket: client });
	}

	announce() {
		const message = JSON.stringify({ type: "watchers", count: this.ctx.getWebSockets("spectator").length });
		for (const host of this.ctx.getWebSockets("host")) {
			try { host.send(message); } catch (_) {  }
		}
	}

	async webSocketMessage(socket, message) {
		if (!this.ctx.getTags(socket).includes("host")) return;
		if (typeof message !== "string" || message.length > MAX_BYTES) return socket.close(1009, "too large");
		let parsed;
		try { parsed = JSON.parse(message); } catch (_) { return; }
		if (parsed === null || parsed.type !== "view") return;
		const now = Date.now();
		if (now - this.lastPublish < MIN_PUBLISH_MS) await new Promise((r) => setTimeout(r, MIN_PUBLISH_MS));
		this.lastPublish = Date.now();
		await this.ctx.storage.put("view", message);
		await this.ctx.storage.setAlarm(Date.now() + FORGET_AFTER_MS);
		for (const spectator of this.ctx.getWebSockets("spectator")) {
			try { spectator.send(message); } catch (_) {  }
		}
	}

	async webSocketClose(socket, code) {
		try { socket.close(code === 1005 || code === 1006 ? 1000 : code); } catch (_) {  }
		this.announce();
	}

	async alarm() {
		for (const socket of this.ctx.getWebSockets()) socket.close(1000, "expired");
		await this.ctx.storage.deleteAll();
	}
}

const MAX_GAME_BYTES = 512 * 1024;
const MAX_GAME_MESSAGES_PER_SECOND = 40;

function control(event) {
	return JSON.stringify({ type: "relay", event });
}

export class Game {
	constructor(ctx) {
		this.ctx = ctx;
		this.recent = new Map();
	}

	async fetch(request) {
		const key = new URL(request.url).searchParams.get("host");
		const isHost = key !== null;
		const [client, server] = Object.values(new WebSocketPair());
		if (isHost) {
			if (!KEY.test(key)) return new Response("bad host key", { status: 403 });
			const owner = await this.ctx.storage.get("key");
			if (owner !== undefined && owner !== key) return new Response("code already in use", { status: 403 });
			if (owner === undefined) await this.ctx.storage.put("key", key);
			for (const old of this.ctx.getWebSockets("host")) old.close(1000, "replaced");
			this.ctx.acceptWebSocket(server, ["host"]);
			await this.ctx.storage.setAlarm(Date.now() + FORGET_AFTER_MS);
			if (this.ctx.getWebSockets("player").length > 0) server.send(control("peer_joined"));
			return new Response(null, { status: 101, webSocket: client });
		}
		this.ctx.acceptWebSocket(server, ["player"]);
		if (this.ctx.getWebSockets("host").length === 0) {
			server.send(control("no_host"));
			server.close(1000, "no host");
		} else if (this.ctx.getWebSockets("player").length > 1) {
			server.send(control("full"));
			server.close(1000, "full");
		} else {
			for (const host of this.ctx.getWebSockets("host")) {
				try { host.send(control("peer_joined")); } catch (_) {  }
			}
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	async webSocketMessage(socket, message) {
		if (typeof message !== "string" || message.length > MAX_GAME_BYTES) return socket.close(1009, "too large");
		const now = Date.now();
		const stamps = (this.recent.get(socket) ?? []).filter((t) => now - t < 1000);
		stamps.push(now);
		this.recent.set(socket, stamps);
		if (stamps.length > MAX_GAME_MESSAGES_PER_SECOND) return socket.close(1008, "too fast");
		const tags = this.ctx.getTags(socket);
		const toward = tags.includes("host") ? "player" : tags.includes("player") ? "host" : null;
		if (toward === null) return;
		const [target] = this.ctx.getWebSockets(toward).filter((s) => s !== socket);
		if (target !== undefined) { try { target.send(message); } catch (_) {  } }
	}

	async webSocketClose(socket, code) {
		this.recent.delete(socket);
		try { socket.close(code === 1005 || code === 1006 ? 1000 : code); } catch (_) {  }
		const tags = this.ctx.getTags(socket);
		if (tags.includes("host")) {
			for (const player of this.ctx.getWebSockets("player")) {
				try { player.send(control("host_gone")); } catch (_) {  }
			}
		} else if (tags.includes("player") && this.ctx.getWebSockets("player").length <= 1) {
			for (const host of this.ctx.getWebSockets("host")) {
				try { host.send(control("peer_left")); } catch (_) {  }
			}
		}
	}

	async alarm() {
		for (const socket of this.ctx.getWebSockets()) socket.close(1000, "expired");
		await this.ctx.storage.deleteAll();
	}
}
