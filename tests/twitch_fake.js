// A stand-in Twitch for tests/test_twitch.gd:  node tests/twitch_fake.js 19400
"use strict";
const http = require("http");
const crypto = require("crypto");

const port = Number(process.argv[2] || 19400);
let tokenAsks = 0;
let events = null;
let subscriptions = 0;

function push(type, event, id) {
  const data = Buffer.from(JSON.stringify({ metadata: { message_type: type, message_id: id, subscription_type: "channel.channel_points_custom_reward_redemption.add" }, payload: event }));
  const head = data.length < 126 ? Buffer.from([0x81, data.length]) : Buffer.from([0x81, 126, data.length >> 8, data.length & 255]);
  events.write(Buffer.concat([head, data]));
}

const server = http.createServer((request, response) => {
  let body = "";
  request.on("data", (chunk) => (body += chunk));
  request.on("end", () => {
    const reply = (code, data) => { response.writeHead(code, { "Content-Type": "application/json" }); response.end(JSON.stringify(data)); };
    const form = new URLSearchParams(body);
    if (request.url === "/device") return reply(form.get("client_id") === "test-id" ? 200 : 400, { device_code: "d", user_code: "ABCD", verification_uri: "http://not-twitch.invalid/", interval: 0.2, expires_in: 10 });
    if (request.url === "/token") return ++tokenAsks < 2 ? reply(400, { message: "authorization_pending" }) : reply(200, { access_token: "a", refresh_token: "r" });
    if (request.url === "/validate") return request.headers.authorization === "OAuth a" ? reply(200, { user_id: "42" }) : reply(401, {});
    if (request.url === "/eventsub/subscriptions") {
      reply(request.headers.authorization === "Bearer a" && JSON.parse(body).transport.session_id === "s1" ? 202 : 401, {});
      if (++subscriptions === 6) {
        const redeem = { event: { reward: { title: "Hydrate" } } };
        setTimeout(() => { push("notification", redeem, "m1"); push("notification", redeem, "m1"); }, 300);
      }
      return;
    }
    reply(404, {});
  });
});
server.on("upgrade", (request, socket) => {
  const accept = crypto.createHash("sha1").update(request.headers["sec-websocket-key"] + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest("base64");
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`);
  socket.on("error", () => {});
  events = socket;
  push("session_welcome", { session: { id: "s1", keepalive_timeout_seconds: 30 } }, "w");
});
server.listen(port, "127.0.0.1");
setTimeout(() => process.exit(0), 90000);
