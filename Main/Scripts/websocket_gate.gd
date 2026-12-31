extends Node

## Stands in front of the WebSocket server and turns web pages away.
##
## There is no password on the remote control, and a page open in a browser can
## reach 127.0.0.1. Browsers always say which page is calling (the Origin
## header) and programs such as Stream Deck plugins don't, but Godot's
## WebSocket server never shows that header. So the gate reads each request
## first, then passes the bytes on to the server on a private port and path.

const MAX_HEADER := 8192
const MAX_BACKLOG := 4 * 1024 * 1024
const TIMEOUT_MSEC := 7000
const MAX_LINKS := 32

var server := TCPServer.new()
var secret := Crypto.new().generate_random_bytes(16).hex_encode()
var inner_port := 0
var links: Array[Link] = []


class Link:
	var client: StreamPeerTCP
	var inner: StreamPeerTCP
	var request := PackedByteArray()
	var to_inner := PackedByteArray()
	var to_client := PackedByteArray()
	var started := Time.get_ticks_msec()


func listen(port: int, to_port: int) -> int:
	stop()
	inner_port = to_port
	return server.listen(port, "127.0.0.1")


func stop() -> void:
	server.stop()
	for link in links:
		_close(link)
	links.clear()


## The request with its path swapped for the private one, or empty when it comes from a web page.
static func filter_request(request: String, path: String, allow_web: bool) -> String:
	var lines := request.split("\r\n")
	var first := lines[0].split(" ")
	if first.size() != 3 or first[0] != "GET":
		return ""
	if not allow_web:
		for i in range(1, lines.size()):
			if lines[i].get_slice(":", 0).strip_edges().to_lower() == "origin":
				return ""
	lines[0] = "GET /%s HTTP/1.1" % path
	return "\r\n".join(lines)


func _process(_delta: float) -> void:
	while server.is_connection_available():
		var link := Link.new()
		link.client = server.take_connection()
		if links.size() < MAX_LINKS:
			links.append(link)
		else:
			_close(link)
	for link in links.duplicate():
		if not _service(link):
			_close(link)
			links.erase(link)


## False once the connection is finished or refused.
func _service(link: Link) -> bool:
	link.client.poll()
	if link.client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	if link.inner == null:
		return _read_request(link)
	link.inner.poll()
	if link.inner.get_status() == StreamPeerTCP.STATUS_CONNECTING:
		return true
	if link.inner.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	link.to_inner.append_array(_read(link.client))
	link.to_client.append_array(_read(link.inner))
	link.to_inner = _write(link.inner, link.to_inner)
	link.to_client = _write(link.client, link.to_client)
	return link.to_inner.size() < MAX_BACKLOG and link.to_client.size() < MAX_BACKLOG


func _read_request(link: Link) -> bool:
	link.request.append_array(_read(link.client))
	var text := link.request.get_string_from_ascii()
	var end := text.find("\r\n\r\n")
	if end < 0:
		return link.request.size() < MAX_HEADER and Time.get_ticks_msec() - link.started < TIMEOUT_MSEC
	var passed := filter_request(text.substr(0, end + 4), secret, Settings.theme_settings.websocket_allow_web)
	if passed.is_empty():
		link.client.put_data("HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_ascii_buffer())
		return false
	link.to_inner = passed.to_ascii_buffer() + link.request.slice(end + 4)
	link.inner = StreamPeerTCP.new()
	return link.inner.connect_to_host("127.0.0.1", inner_port) == OK


func _read(peer: StreamPeerTCP) -> PackedByteArray:
	var waiting := peer.get_available_bytes()
	if waiting <= 0:
		return PackedByteArray()
	return peer.get_data(waiting)[1]


## Writes what the socket will take now and returns the rest, so a slow reader never stalls the app.
func _write(peer: StreamPeerTCP, data: PackedByteArray) -> PackedByteArray:
	if data.is_empty():
		return data
	var result := peer.put_partial_data(data)
	return data.slice(result[1]) if result[0] == OK else data


func _close(link: Link) -> void:
	link.client.disconnect_from_host()
	if link.inner:
		link.inner.disconnect_from_host()
