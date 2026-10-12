@icon("res://addons/tentacle/icons/tentacle.png")
class_name TentacleRuntime
extends Node

## The Tentacle session, as a Godot node. **This is the entry point.**
##
## Installed as an autoload named [code]Tentacle[/code] (the addon's
## [EditorPlugin] does that when you enable it), a game reaches everything from
## anywhere without wiring a reference through its own object graph:
##
## [codeblock]
## func _ready() -> void:
##     Tentacle.stream.OnChatMessage_Anywhere.connect(_on_chat)
##     Tentacle.viewers.OnViewerAdded.connect(_on_viewer)
## [/codeblock]
##
## As an autoload it outlives every scene, so changing scenes never drops the
## connection or resets the viewer cache, and it keeps running while the game is
## paused, so a pause menu never drops it either.

# The autoload is named Tentacle after Unreal's ATentacle actor; the class keeps the
# Tentacle-prefixed name it has on Unity too, because neither is a Blueprint-visible type.
#
# Why an autoload rather than a node you place in a scene: both shapes exist in the other
# plugins - Unreal users expect a placed actor they configure in the details panel, Unity
# users expect a singleton - and Godot users reach for an autoload first for anything
# that outlives a scene, which a network session does. It also answers the two questions
# the ambient form has to: the editor plugin builds it, and Node._exit_tree tears it down.
#
# This node is deliberately thin. It owns a TentacleClient, pumps it from Node._process,
# resolves endpoints, and supplies the things the engine-neutral core cannot reach: the
# engine version, the project name, an instance id. Everything else lives in the core.

# The seven surfaces, plus connection state, are reached through these.

## Stream events, chat, and the game's own chat messages.
var stream: Tentacle_Stream:
	get:
		return _client.stream

## Controls this game puts in Tentacle's custom-controls panel.
var custom_controls: Tentacle_CustomControls:
	get:
		return _client.custom_controls

## Named events the streamer configured.
var custom_events: Tentacle_CustomEvents:
	get:
		return _client.custom_events

## Per-viewer values the streamer defined.
var viewer_properties: Tentacle_ViewerProperties:
	get:
		return _client.viewer_properties

## Every viewer this session has been told about.
var viewers: Tentacle_Viewers:
	get:
		return _client.viewers

## OBS requests relayed through Tentacle.
var obs: Tentacle_Obs:
	get:
		return _client.obs

## Tentacle's chat bot as the streamer configured it, with every command it answers, kept
## current.
var bot: Tentacle_Bot:
	get:
		return _client.bot

## Where the connection stands.
var connection_status: TclConnectionStatus.Value:
	get:
		return _client.connection_status

## True while a session is open. See [method connect_session] for the naming.
var is_session_connected: bool:
	get:
		return _client.is_session_connected

## The server-assigned session id. Empty while not connected.
var session_id: String:
	get:
		return _client.session_id

## This process's Tentacle instance id.
##
## Deliberately not [code]instance_id[/code]: that is [Object]'s own, and shadowing
## it breaks things in ways whose errors name neither.
var tentacle_instance_id: String:
	get:
		return _instance_id

## The whole client, for anything these shortcuts do not cover.
var client: TentacleClient:
	get:
		return _client

## The tRPC client, for procedures the surfaces do not wrap.
var http_client: TclHttpClient:
	get:
		return _http

## The endpoints currently in use, or null before the first attempt.
var endpoints: TentacleEndpoints:
	get:
		return _endpoints

# --- Configuration ------------------------------------------------------------
#
# The autoload takes these from Project Settings (TentacleProjectSettings) as it becomes
# ready; a runtime a scene instances takes them from its own Inspector. Either way, a
# value assigned before the node is ready wins, which is how code configures it early -
# and how the test runner holds the host project's autoload offline.

## Connect as soon as the node is ready. The autoload reads this from the
## [code]tentacle/connection/auto_connect[/code] Project Setting.
@export var auto_connect: bool = true:
	set(value):
		auto_connect = value
		_assigned[&"auto_connect"] = true

## The name shown beside the session in Tentacle. Empty means the project name. The
## autoload reads this from the [code]tentacle/connection/session_label[/code] Project
## Setting.
@export var session_label: String = "":
	set(value):
		session_label = value
		_assigned[&"session_label"] = true

## Where to look for Tentacle's discovery file. Leave empty unless you are running
## an isolated Tentacle instance.
@export_dir var data_directory_override: String = "":
	set(value):
		data_directory_override = value
		_assigned[&"data_directory_override"] = true

## Seconds before the first retry.
@export_range(0.25, 60.0, 0.05, "or_greater", "suffix:s") var reconnect_initial_delay: float = 1.0:
	set(value):
		reconnect_initial_delay = value
		_assigned[&"reconnect_initial_delay"] = true
		_client.session.reconnect.initial_delay = value

## The ceiling retries back off to, in seconds.
@export_range(0.25, 300.0, 0.05, "or_greater", "suffix:s") var reconnect_max_delay: float = 30.0:
	set(value):
		reconnect_max_delay = value
		_assigned[&"reconnect_max_delay"] = true
		_client.session.reconnect.max_delay = value

## How many recent event ids are remembered, so a replayed event arrives once.
## Zero disables de-duplication.
@export_range(0, 10000, 1, "or_greater") var stream_deduplication_window: int = 100:
	set(value):
		stream_deduplication_window = value
		_assigned[&"stream_deduplication_window"] = true
		_client.stream_deduplication_window = value

## Load the viewer-property registry as each session opens.
@export var refresh_registry_on_connect: bool = true:
	set(value):
		refresh_registry_on_connect = value
		_assigned[&"refresh_registry_on_connect"] = true
		_client.refresh_registry_on_connect = value

## The settings assigned before this node was ready, which Project Settings leave alone.
var _assigned: Dictionary[StringName, bool] = {}

# --- Signals, re-emitted from the core so a scene can wire them directly. ----

## The session's position changed.
signal OnConnectionStatusChanged(status: TclConnectionStatus.Value)

## A session opened and carries this id. A reconnect brings a new one.
signal OnSessionOpened(session_id: String)

## The running instance, for code that cannot reach the autoload by name.
##
## The autoload is called [code]Tentacle[/code] by default, but a user may rename it,
## so the scene-authored control and listener nodes find the session through this
## rather than through a hardcoded [code]/root/Tentacle[/code] path.
static var _singleton: TentacleRuntime = null

## The runtime this one displaced as [member _singleton], handed back when this one
## leaves - so removing a second runtime does not strand the scene nodes while the
## first is still installed.
var _displaced: TentacleRuntime = null

var _client: TentacleClient = null
var _http: TclHttpClient = null
var _rpc: TentacleHttpRpc = null
var _endpoints: TentacleEndpoints = null
var _instance_id: String = ""


## The running Tentacle runtime, or null when the addon's autoload is not installed.
static func instance() -> TentacleRuntime:
	return _singleton


func _enter_tree() -> void:
	# Last one in wins, which matters only if a project installs two - in which case
	# the second is a mistake worth saying so about.
	if _singleton != null and _singleton != self:
		TentacleLog.warn(
			"a second TentacleRuntime entered the tree; the scene-authored nodes will "
			+ "use the most recent one"
		)
		_displaced = _singleton
	_singleton = self


func _init() -> void:
	# Built in _init rather than _ready so a game may configure the client, or
	# subscribe to a surface, before the node enters the tree.
	_instance_id = _build_instance_id()
	_client = TentacleClient.new(TentacleWebSocket.new())
	_client.session.status_changed.connect(
		func(status: TclConnectionStatus.Value) -> void:
			OnConnectionStatusChanged.emit(status)
	)
	_client.session.session_opened.connect(
		func(new_id: String) -> void: OnSessionOpened.emit(new_id)
	)
	_client.session.url_provider = _resolve_engine_url


func _ready() -> void:
	# The editor loads the addon's scripts too, and an editor-side session would
	# show in Tentacle's Engines list as a phantom game nobody started.
	if Engine.is_editor_hint():
		set_process(false)
		return

	# Before the identity is built and before auto-connect is read, so both see them.
	if _is_project_autoload():
		TentacleProjectSettings.apply_to(self, _assigned)

	_http = TclHttpClient.new()
	add_child(_http)
	_rpc = TentacleHttpRpc.new(_http)
	_client.bind_rpc(_rpc)

	_client.session.identity = _build_identity()

	# A polled network client has to keep running while the game is paused. As an
	# autoload this node's parent is the root, where an inherited process mode
	# resolves to PAUSABLE - so any ordinary pause menu would stop _process, which
	# stops polling, which stops answering the server's pings. Tentacle pings every
	# 15s and reaps at 45s, so pausing that long would drop the session, lose every
	# event that arrived meanwhile, and come back with a different session id.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)

	if auto_connect:
		connect_session()


func _process(delta: float) -> void:
	_client.advance(delta)


func _exit_tree() -> void:
	# The OS socket and its buffers outlive this node unless it is closed here.
	_client.disconnect_session()
	if _singleton == self:
		var fallback := _displaced
		_singleton = fallback if is_instance_valid(fallback) and fallback.is_inside_tree() else null
	_displaced = null


# The Unreal and Unity plugins call these Connect / Disconnect / IsConnected; the words
# survive, only the suffix is Godot's.
## Starts connecting, and keeps retrying until [method disconnect_session].
##
## Named [code]connect_session[/code] rather than [code]connect[/code] because
## [method Object.connect] is a non-virtual member of every Godot object - the same
## reason [method disconnect_session] and [member is_session_connected] are spelled
## as they are.
func connect_session() -> void:
	_client.connect_session()


## Closes the session and stops retrying.
func disconnect_session() -> void:
	_client.disconnect_session()


# --- Internals ---------------------------------------------------------------

## Re-resolves the engine socket URL, called fresh on every attempt.
##
## Tentacle may have started, or restarted onto a different port, since the last
## one, so the endpoints are read again rather than remembered. The HTTP base URL is
## updated at the same time for the same reason.
func _resolve_engine_url() -> String:
	_endpoints = TentacleEndpoints.resolve(data_directory_override)
	if _rpc != null:
		_rpc.set_base_url(_endpoints.http_base_url)
	return _endpoints.engine_socket_url


## Builds the handshake identity from what only the engine can tell: its version, the
## project's name, and whether this is an editor run.
func _build_identity() -> TentacleEngineIdentity:
	var identity := TentacleEngineIdentity.new()
	identity.engine = "godot"
	identity.engine_version = str(Engine.get_version_info().get("string", ""))
	identity.plugin_version = TentacleVersion.PLUGIN
	identity.instance_id = _instance_id

	var label := session_label.strip_edges()
	if label.is_empty():
		label = str(ProjectSettings.get_setting("application/config/name", ""))
		# An editor marker, so a game run from the editor is distinguishable from an
		# exported build in Tentacle's Engines list. Matches what the other plugins
		# append.
		if OS.has_feature("editor"):
			label += " (editor)"
	identity.label = label
	return identity


## An id unique to this process.
##
## Must differ between two processes running the same project: custom controls are
## scoped to the session that registered them, so without a distinct id Tentacle
## cannot tell an editor run's controls from an exported build's.
func _build_instance_id() -> String:
	return "%x-%x" % [Time.get_ticks_usec(), randi()]


## True when this node is installed as one of the project's autoloads - a direct child
## of the root under a name Project Settings lists as one - which is the one runtime that
## reads its settings from Project Settings.
func _is_project_autoload() -> bool:
	if not is_inside_tree() or get_parent() != get_tree().root:
		return false
	return ProjectSettings.has_setting("autoload/" + String(name))
