class_name TentacleClient
extends RefCounted

## Everything Tentacle exposes, behind one object.
##
## Owns the session and the seven surfaces, and routes every message from Tentacle to the
## surface that handles it: [member stream], [member custom_controls],
## [member custom_events], [member viewer_properties], [member viewers], [member obs]
## and [member bot], plus connection state.
##
## [TentacleRuntime], the [code]Tentacle[/code] autoload, builds one of these and drives
## it every frame, so a game normally reaches the surfaces through the autoload rather
## than through this class.

# Engine-neutral throughout: hand it a TentacleSocket and a TentacleRpc and it works with
# no scene, no node, and no play mode, which is what the addon's tests do. TentacleRuntime
# in runtime/ is the thin engine shell that builds one of these and pumps it from
# Node._process.
#
# The surfaces are deliberately the same seven every Tentacle plugin exposes, under the
# same names.

## Stream events, chat, and the game's own chat messages.
var stream: Tentacle_Stream = null

## Controls this game puts in Tentacle's custom-controls panel.
var custom_controls: Tentacle_CustomControls = null

## Named events the streamer configured.
var custom_events: Tentacle_CustomEvents = null

## Per-viewer values the streamer defined.
var viewer_properties: Tentacle_ViewerProperties = null

## Every viewer this session has been told about.
var viewers: Tentacle_Viewers = null

## OBS requests relayed through Tentacle.
var obs: Tentacle_Obs = null

## Tentacle's chat bot as the streamer configured it, with every command it answers, kept
## current.
var bot: Tentacle_Bot = null

## The connection state machine.
var session: TentacleSession = null

## Whether to load the viewer-property registry as each session opens.
var refresh_registry_on_connect: bool = true

## How many recent event ids to remember, so a replayed event is delivered once.
var stream_deduplication_window: int = TentacleDeduplicator.DEFAULT_CAPACITY:
	set(value):
		stream_deduplication_window = maxi(value, 0)
		_dedup.capacity = stream_deduplication_window

var _dedup: TentacleDeduplicator = TentacleDeduplicator.new()
var _rpc: TentacleRpc = null


func _init(socket: TentacleSocket = null, rpc: TentacleRpc = null) -> void:
	_rpc = rpc if rpc != null else TentacleRpc.new()

	session = TentacleSession.new(socket)
	session.frame.connect(_on_frame)
	session.session_opened.connect(_on_session_opened)

	viewer_properties = Tentacle_ViewerProperties.new(_rpc)
	viewers = Tentacle_Viewers.new(viewer_properties)
	viewer_properties.bind_viewers(viewers)
	stream = Tentacle_Stream.new(session, _rpc)
	custom_controls = Tentacle_CustomControls.new(session)
	custom_events = Tentacle_CustomEvents.new()
	obs = Tentacle_Obs.new(session)
	bot = Tentacle_Bot.new()


## Where the connection stands.
var connection_status: TclConnectionStatus.Value:
	get:
		return session.status if session != null else TclConnectionStatus.Value.DISCONNECTED


# One dodge, applied consistently, so a user learns a single rule rather than three;
# Unreal and Unity spell these Connect / Disconnect / IsConnected, and only the suffix is
# Godot's.
## True while a session is open.
##
## Named [code]is_session_connected[/code] rather than [code]is_connected[/code]
## because [method Object.is_connected] is a non-virtual member of every Godot
## object - the same collision that gives [method connect_session] and
## [method disconnect_session] their suffix.
var is_session_connected: bool:
	get:
		return connection_status == TclConnectionStatus.Value.CONNECTED


## The server-assigned session id, empty while not connected.
var session_id: String:
	get:
		return session.session_id if session != null else ""


## Points the client at a different RPC transport. The [code]Tentacle[/code] autoload
## calls this itself once its [TclHttpClient] node exists.
##
## Every surface is rebound **in place** rather than replaced, so signal connections a
## game already made to [member stream] and the rest keep working.
func bind_rpc(rpc: TentacleRpc) -> void:
	# None is replaced because a game subscribes to stream as early as it can, and
	# swapping the object out from under it would drop those connections with nothing to
	# indicate why.
	_rpc = rpc
	viewer_properties.bind_rpc(rpc)
	stream.bind_rpc(rpc)


## Starts connecting, and keeps retrying until [method disconnect_session].
func connect_session() -> void:
	session.connect_session()


## Closes the session and stops retrying.
func disconnect_session() -> void:
	session.disconnect_session()
	_dedup.clear()


## Drives everything forward by [param delta] seconds.
func advance(delta: float) -> void:
	session.advance(delta)


# --- Routing -----------------------------------------------------------------

func _on_session_opened(_new_session_id: String) -> void:
	# Tentacle drops a session's controls the moment its socket closes, so every new
	# session starts by replaying the whole registry.
	custom_controls.replay()
	if refresh_registry_on_connect:
		viewer_properties.refresh_registry()


# Routing on the wire type in one place, rather than subscribing to a signal per message
# type, is what keeps a message type added upstream from arriving somewhere nothing is
# listening: anything unrecognised reaches the log below.
## Routes one inbound frame onto the surface that owns it.
func _on_frame(type: String, data: Dictionary) -> void:
	match type:
		"Stream_Event":
			_route_stream_event(data)
		"Stream_ChatJoin":
			stream.handle_chat_join(viewers.upsert_viewer(TclJson.read_value(data, "viewer")))
		"CustomEvents_Event":
			custom_events.handle_event(data, viewers.upsert_viewer(TclJson.read_value(data, "viewer")))
		"CustomEvents_Definitions":
			custom_events.handle_definitions(data)
		"Bot_Commands":
			bot.handle_commands(data)
		"CustomControls_ControlEvent":
			custom_controls.handle_control_event(data)
		"CustomControls_Initialize":
			# Tentacle asking for the registry, which it does once right after
			# welcoming a session.
			custom_controls.replay()
		"ViewerAction_Action":
			# Deliberately unhandled. Viewer actions are still an experimental app
			# feature, so no Tentacle plugin surfaces them: the generated types exist
			# because they follow the app's type surface, and that is all.
			pass
		_:
			# Forward-compatible by design: a newer Tentacle may send a type this
			# version has never heard of, and that must not cost the session.
			TentacleLog.info('ignoring message type "%s"; this version does not handle it' % type)


## Routes one stream event, de-duplicating before the viewer is merged.
func _route_stream_event(data: Dictionary) -> void:
	var stream_event := TclStreamEventBase.parse(TclJson.read_object(data, "event"))
	if stream_event == null:
		return

	# De-duplicate **before** merging the viewer: a replayed event carries a stale
	# viewer snapshot that must not overwrite fresher cache state.
	if not _dedup.remember(stream_event.id):
		return

	stream.handle_event(stream_event, viewers.upsert_viewer(TclJson.read_value(data, "viewer")))
