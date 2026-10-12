class_name TentacleWebSocket
extends TentacleSocket

## A [TentacleSocket] over the generated [TclSocketClient], which uses Godot's
## [WebSocketPeer]. This is the transport the [code]Tentacle[/code] autoload uses.

# The engine-layer half of the transport seam: WebSocketPeer lives here so the core never
# sees it. Thin by design - it forwards three signals and five calls, and holds no state
# of its own beyond the client it owns.

var _client: TclSocketClient = TclSocketClient.new()


func _init() -> void:
	_client.socket_opened.connect(func() -> void: opened.emit())
	_client.socket_closed.connect(func(code: int, reason: String) -> void:
		closed.emit(code, reason)
	)
	# One inbound signal carrying the wire type, so a message type added upstream
	# cannot arrive on a signal nothing subscribed to. The core routes on the type.
	_client.message_received.connect(func(type: String, data: Dictionary) -> void:
		message.emit(type, data)
	)


func open_url(url: String) -> Error:
	return _client.connect_to_url(url)


func close_socket() -> void:
	_client.close_connection()


func poll_socket() -> void:
	_client.poll()


func is_socket_open() -> bool:
	return _client.is_open()


func send_envelope(type: String, data: Dictionary) -> Error:
	return _client.send_message(type, data)
