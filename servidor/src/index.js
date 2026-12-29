// Servidor de salas de SergiGame (Cloudflare Workers + Durable Objects).
//
// Solo reenvía: cada sala es un objeto con hasta 4 jugadores. No entiende el juego, no guarda nada en disco y no conoce
// nombres ni datos de nadie. La partida la lleva el móvil del anfitrión.
//
//   wss://…/sala/CODIGO?rol=crear | entrar
//   Binario, del jugador al servidor:  [a quién (0 = todos los demás)] + datos
//   Binario, del servidor al jugador:  [de quién] + datos
//   Texto (JSON), del servidor:        hola, entra, sale, anfitrion
//   Si no se puede entrar, cierra con el código 4000 y el motivo

const MAX_PLAYERS = 4;
const MAX_BYTES = 60001;
const MAX_PER_SECOND = 120;        // mensajes de un jugador; por encima se le echa
const CODE = /^\/sala\/([2-9A-HJ-NP-Z]{5})$/;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/") return new Response("Servidor de salas de SergiGame en marcha.\n");
    const m = url.pathname.match(CODE);
    if (!m) return new Response("No encontrado\n", { status: 404 });
    if (request.headers.get("Upgrade") !== "websocket") return new Response("Hace falta WebSocket\n", { status: 426 });
    return env.SALAS.get(env.SALAS.idFromName(m[1])).fetch(request);
  },
};

export class Sala {
  constructor(state) {
    this.state = state;
    this.pace = new Map();
  }

  // Los datos de cada jugador van pegados a su conexión: así sobreviven si Cloudflare duerme la sala.
  all() {
    return this.state.getWebSockets().filter((w) => w.readyState === 1 && w.deserializeAttachment())
      .map((ws) => ({ ws, ...ws.deserializeAttachment() })).sort((a, b) => a.id - b.id);
  }

  async fetch(request) {
    const create = new URL(request.url).searchParams.get("rol") === "crear";
    const inside = this.all();
    const [client, server] = Object.values(new WebSocketPair());
    this.state.acceptWebSocket(server);
    const no = create && inside.length ? "ocupada" : !create && !inside.length ? "no existe" : inside.length >= MAX_PLAYERS ? "llena" : "";
    if (no) {
      server.close(4000, no);
      return new Response(null, { status: 101, webSocket: client });
    }
    const id = inside.reduce((n, p) => Math.max(n, p.id), 0) % 250 + 1;
    const host = inside.length ? inside.find((p) => p.host) || inside[0] : null;
    server.serializeAttachment({ id, host: !host });
    server.send(JSON.stringify({ t: "hola", id, anfitrion: host ? host.id : id }));
    for (const p of inside) p.ws.send(JSON.stringify({ t: "entra", id }));
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(ws, data) {
    const me = ws.deserializeAttachment();
    if (!me) return;
    const now = Date.now();
    const pace = this.pace.get(me.id) || { at: now, n: 0 };
    if (now - pace.at > 1000) { pace.at = now; pace.n = 0; }
    pace.n++;
    this.pace.set(me.id, pace);
    if (pace.n > MAX_PER_SECOND) return this.gone(ws, "demasiados mensajes");
    if (typeof data === "string") {
      let m;
      try { m = JSON.parse(data); } catch { return; }
      if (m.t === "echar" && me.host) {
        const p = this.all().find((o) => o.id === m.id && o.id !== me.id);
        if (p) this.gone(p.ws, "fuera");
      }
      return;
    }
    const bytes = new Uint8Array(data);
    if (bytes.length < 2 || bytes.length > MAX_BYTES) return;
    const to = bytes[0];
    bytes[0] = me.id;
    for (const p of this.all()) if (p.id !== me.id && (to === 0 || p.id === to)) p.ws.send(bytes);
  }

  webSocketClose(ws) { this.gone(ws, "adios"); }
  webSocketError(ws) { this.gone(ws, "error"); }

  gone(ws, why) {
    const me = ws.deserializeAttachment();
    if (!me) return;
    ws.serializeAttachment(null);
    this.pace.delete(me.id);
    try { ws.close(4001, why); } catch { /* ya estaba cerrada */ }
    const rest = this.all();
    for (const p of rest) p.ws.send(JSON.stringify({ t: "sale", id: me.id }));
    if (me.host && rest.length) {
      rest[0].ws.serializeAttachment({ id: rest[0].id, host: true });
      for (const p of rest) p.ws.send(JSON.stringify({ t: "anfitrion", id: rest[0].id }));
    }
  }
}
