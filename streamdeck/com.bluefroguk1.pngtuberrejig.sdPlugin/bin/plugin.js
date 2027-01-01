// Stream Deck plugin for PNGTuber Rejig. No packages: Node 24 has WebSocket built in.
// Each key press becomes a command to Rejig's WebSocket server; Rejig's status
// messages light the keys.
"use strict";

const arg = (name) => process.argv[process.argv.indexOf(name) + 1];
const prefix = "com.bluefroguk1.pngtuberrejig.";

const deck = new WebSocket(`ws://127.0.0.1:${arg("-port")}`);
const keys = new Map(); // context -> { action, settings }
let port = 9322;
let rejig = null;
let status = {};
let inspector = null; // the key whose settings page is open

const toDeck = (message) => deck.send(JSON.stringify(message));

function connect() {
  const socket = new WebSocket(`ws://127.0.0.1:${port}`);
  rejig = socket;
  socket.onopen = () => socket.send(JSON.stringify({ event: "subscribe_status" }));
  socket.onmessage = (e) => onRejig(JSON.parse(e.data));
  socket.onerror = () => {};
  socket.onclose = () => {
    if (rejig !== socket) return;
    rejig = null;
    status = {};
    paint();
    setTimeout(() => rejig || connect(), 3000);
  };
}

function send(command) {
  if (!rejig || rejig.readyState !== WebSocket.OPEN) return false;
  rejig.send(JSON.stringify(command));
  return true;
}

function onRejig(message) {
  if (message.event === "status") {
    status = message;
    paint();
  } else if (inspector && (message.event === "list_states" || message.event === "list_sprites")) {
    const list = message.states || message.sprites || [];
    toDeck({ event: "sendToPropertyInspector", context: inspector.context, action: inspector.action, payload: { names: list.map((item) => item.name) } });
  } else if (message.result === "failed") {
    for (const [context, key] of keys) if (key.pressed) toDeck({ event: "showAlert", context });
  }
  for (const key of keys.values()) key.pressed = false;
}

// Rejig takes a state's name or its number, so match either.
const isCurrent = (name) => Boolean(name) && (name === status.state_name || Number(name) === status.state_id);

function paint() {
  for (const [context, key] of keys) {
    const on = { pause: status.throwables_paused, mic: status.mic_muted, tracking: status.tracking }[key.action];
    if (on !== undefined || ["pause", "mic", "tracking"].includes(key.action)) {
      toDeck({ event: "setState", context, payload: { state: on ? 1 : 0 } });
    } else if (key.action === "state") {
      const on = isCurrent(key.settings.name);
      toDeck({ event: "setState", context, payload: { state: on ? 1 : 0 } });
      toDeck({ event: "setTitle", context, payload: { title: `${key.settings.name || ""}\n${on ? "ON" : "OFF"}` } });
    }
  }
}

function command(key) {
  const name = key.settings.name || "";
  switch (key.action) {
    case "state": return { event: "state", state_name: isCurrent(name) ? "1" : name };
    case "sprite": return { event: "toggle_sprite", sprite_name: name };
    case "throw": return name ? { event: "throw_item", item_name: name, amount: Number(key.settings.amount) || 1 } : { event: "throw_random" };
    case "pause": return { event: "toggle_throwables_pause" };
    case "mic": return { event: "mute_mic" };
    case "tracking": return { event: "tracking", action: "toggle" };
  }
}

deck.onopen = () => {
  toDeck({ event: arg("-registerEvent"), uuid: arg("-pluginUUID") });
  toDeck({ event: "getGlobalSettings", context: arg("-pluginUUID") });
  connect();
};
deck.onclose = () => process.exit(0);

deck.onmessage = (e) => {
  const { event, action, context, payload } = JSON.parse(e.data);
  const short = action && action.slice(prefix.length);
  if (event === "willAppear" || (event === "didReceiveSettings" && keys.has(context))) {
    keys.set(context, { action: short, settings: payload.settings || {} });
    paint();
  } else if (event === "willDisappear") {
    keys.delete(context);
  } else if (event === "keyDown") {
    const key = keys.get(context) || { action: short, settings: payload.settings || {} };
    key.pressed = true;
    if (!send(command(key))) toDeck({ event: "showAlert", context });
  } else if (event === "sendToPlugin") {
    inspector = { context, action };
    if (payload.list) send({ event: payload.list });
  } else if (event === "didReceiveGlobalSettings") {
    const wanted = Number(payload.settings.port) || 9322;
    if (wanted !== port) {
      port = wanted;
      if (rejig) rejig.close();
    }
  }
};
