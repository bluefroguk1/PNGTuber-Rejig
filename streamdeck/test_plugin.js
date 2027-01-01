// Runs the plugin against a stand-in Stream Deck and a running PNGTuber Rejig
// with its WebSocket server on the port given:  node test_plugin.js 19322
"use strict";
const http = require("http");
const crypto = require("crypto");
const { spawn } = require("child_process");
const path = require("path");

const rejigPort = Number(process.argv[2] || 9322);
const U = "com.bluefroguk1.pngtuberrejig.";
let socket, plugin, buffer = Buffer.alloc(0);
const received = [];

function frame(message) {
  const data = Buffer.from(JSON.stringify(message));
  const head = data.length < 126 ? Buffer.from([0x81, data.length]) : Buffer.from([0x81, 126, data.length >> 8, data.length & 255]);
  socket.write(Buffer.concat([head, data]));
}

function read(chunk) {
  buffer = Buffer.concat([buffer, chunk]);
  while (buffer.length >= 2) {
    let length = buffer[1] & 127, at = 2;
    if (length === 126) { length = buffer.readUInt16BE(2); at = 4; }
    if (buffer.length < at + 4 + length) return;
    const mask = buffer.subarray(at, at + 4);
    const data = Buffer.from(buffer.subarray(at + 4, at + 4 + length)).map((byte, i) => byte ^ mask[i % 4]);
    if ((buffer[0] & 15) === 1) received.push(JSON.parse(Buffer.from(data).toString()));
    buffer = buffer.subarray(at + 4 + length);
  }
}

const sleep = (ms) => new Promise((done) => setTimeout(done, ms));
let failures = 0;
function check(ok, what) {
  console.log(ok ? "  ok  " : "  FAIL", what);
  if (!ok) failures++;
}
async function until(test) {
  for (let i = 0; i < 60; i++) {
    const found = received.find(test);
    if (found) return found;
    await sleep(100);
  }
}
const appear = (context, action, settings) => frame({ event: "willAppear", action: U + action, context, payload: { settings } });
const press = (context, action) => { received.length = 0; frame({ event: "keyDown", action: U + action, context, payload: { settings: {} } }); };

const server = http.createServer();
server.on("upgrade", async (request, connection) => {
  const accept = crypto.createHash("sha1").update(request.headers["sec-websocket-key"] + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest("base64");
  connection.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`);
  socket = connection;
  socket.on("data", read);
  socket.on("error", () => {});

  check(await until((m) => m.event === "registerPlugin"), "the plugin registers");
  frame({ event: "didReceiveGlobalSettings", payload: { settings: { port: rejigPort } } });
  appear("mic", "mic", {});
  appear("state", "state", { name: "2" });
  appear("bad", "sprite", { name: "no such layer" });
  await sleep(4000);

  press("mic", "mic");
  check(await until((m) => m.event === "setState" && m.context === "mic" && m.payload.state === 1), "muting lights the key");
  press("mic", "mic");
  check(await until((m) => m.event === "setState" && m.context === "mic" && m.payload.state === 0), "unmuting clears it");
  press("state", "state");
  check(await until((m) => m.event === "setState" && m.context === "state" && m.payload.state === 1), "the key turns on with its state");
  check(await until((m) => m.event === "setTitle" && m.context === "state" && m.payload.title === "2\nON"), "and says so");
  press("state", "state");
  check(await until((m) => m.event === "setState" && m.context === "state" && m.payload.state === 0), "a second press goes back and turns it off");
  check(await until((m) => m.event === "setTitle" && m.context === "state" && m.payload.title === "2\nOFF"), "and says so too");
  press("bad", "sprite");
  check(await until((m) => m.event === "showAlert" && m.context === "bad"), "a command Rejig refuses raises an alert");
  received.length = 0;
  frame({ event: "sendToPlugin", action: U + "state", context: "state", payload: { list: "list_states" } });
  const list = await until((m) => m.event === "sendToPropertyInspector");
  check(list && list.payload.names.length > 1, "the settings page gets the state names");

  console.log(failures ? `${failures} check(s) failed` : "All checks passed");
  plugin.kill();
  process.exit(failures ? 1 : 0);
});
server.listen(0, "127.0.0.1", () => {
  const file = path.join(__dirname, "com.bluefroguk1.pngtuberrejig.sdPlugin", "bin", "plugin.js");
  plugin = spawn(process.execPath, [file, "-port", server.address().port, "-pluginUUID", "test", "-registerEvent", "registerPlugin", "-info", "{}"], { stdio: "inherit" });
});
