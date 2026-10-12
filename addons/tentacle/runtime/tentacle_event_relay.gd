@icon("res://addons/tentacle/icons/event.svg")
class_name TentacleEventRelay
extends TclStreamPlatformEventRelay

## Re-emits every signal of the [code]Tentacle[/code] autoload and its surfaces, so a
## scene can connect them from the editor's Node dock.
##
## The autoload lives outside every scene, so the editor cannot show its signals while
## you edit one. Put a TentacleEventRelay in the scene, select it, and its Node dock
## lists every Tentacle signal - [signal OnChatMessage_Anywhere],
## [signal OnDonation_Anywhere], [signal TclStreamPlatformEventRelay.OnCheer_Twitch],
## [signal OnCustomEvent], [signal OnConnectionStatusChanged] and the rest - to connect
## to your own nodes like any other. Each one carries the same name and the same typed
## parameters as the signal it relays, so a handler written for one works for the other.
##
## The relay listens while it is in the tree and lets go when it leaves, so there is
## nothing to disconnect by hand. Several may coexist. Connecting in code works as well,
## though code can reach the same signals on the autoload directly:
## [code]Tentacle.stream.OnChatMessage_Anywhere.connect(...)[/code].

# No Unreal counterpart - an Unreal level holds the ATentacle actor itself - so it keeps
# the Tentacle-prefixed name Unity's TentacleEventRelay component has. Unity's relays the
# Anywhere surface; this one relays every signal the autoload and its surfaces declare,
# which test_event_relay.gd holds to exactly that set, name for name and type for type.
# The per-kind Twitch and Kick signals are declared by the generated base, so they stay
# in step with Tentacle_Stream's generated base; the rest are declared here.

# --- The session -------------------------------------------------------------

## The session's position changed. Relays [signal TentacleRuntime.OnConnectionStatusChanged].
signal OnConnectionStatusChanged(status: TclConnectionStatus.Value)

## A session opened and carries this id. Relays [signal TentacleRuntime.OnSessionOpened].
signal OnSessionOpened(session_id: String)

# --- Viewers -----------------------------------------------------------------

## A viewer was seen for the first time. Relays [signal Tentacle_Viewers.OnViewerAdded].
signal OnViewerAdded(viewer: TclViewer)

# --- Stream ------------------------------------------------------------------

## Every stream event. Relays [signal Tentacle_Stream.OnEvent_Anywhere].
signal OnEvent_Anywhere(event: TclStreamEventBase, viewer: TclViewer)

## Every Twitch event. Relays [signal Tentacle_Stream.OnEvent_Twitch].
signal OnEvent_Twitch(event: TclStreamEvent_Twitch_Base, viewer: TclViewer)

## Every Kick event. Relays [signal Tentacle_Stream.OnEvent_Kick].
signal OnEvent_Kick(event: TclStreamEvent_Kick_Base, viewer: TclViewer)

## A viewer joined chat. Relays [signal Tentacle_Stream.OnChatJoin_Anywhere].
signal OnChatJoin_Anywhere(viewer: TclViewer)

## A chat message that is not a command. Relays
## [signal Tentacle_Stream.OnChatMessage_Anywhere].
signal OnChatMessage_Anywhere(chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer)

## A chat command. Relays [signal Tentacle_Stream.OnChatCommand_Anywhere].
signal OnChatCommand_Anywhere(chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer)

## A chat message carrying emojis. Relays
## [signal Tentacle_Stream.OnChatMessageWithEmojis_Anywhere].
signal OnChatMessageWithEmojis_Anywhere(
	chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer
)

## A chat message carrying emotes. Relays
## [signal Tentacle_Stream.OnChatMessageWithEmotes_Anywhere].
signal OnChatMessageWithEmotes_Anywhere(
	chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer
)

## A viewer joined Twitch chat. Relays [signal Tentacle_Stream.OnChatJoin_Twitch].
signal OnChatJoin_Twitch(viewer: TclViewer)

## A Twitch chat message that is not a command. Relays
## [signal Tentacle_Stream.OnChatMessage_Twitch].
signal OnChatMessage_Twitch(chat_message: TclStreamEvent_Twitch_ChatMessage, viewer: TclViewer)

## A Twitch chat command. Relays [signal Tentacle_Stream.OnChatCommand_Twitch].
signal OnChatCommand_Twitch(chat_message: TclStreamEvent_Twitch_ChatMessage, viewer: TclViewer)

## A Twitch chat message carrying emojis. Relays
## [signal Tentacle_Stream.OnChatMessageWithEmojis_Twitch].
signal OnChatMessageWithEmojis_Twitch(
	chat_message: TclStreamEvent_Twitch_ChatMessage, viewer: TclViewer
)

## A Twitch chat message carrying emotes. Relays
## [signal Tentacle_Stream.OnChatMessageWithEmotes_Twitch].
signal OnChatMessageWithEmotes_Twitch(
	chat_message: TclStreamEvent_Twitch_ChatMessage, viewer: TclViewer
)

## A viewer joined Kick chat. Relays [signal Tentacle_Stream.OnChatJoin_Kick].
signal OnChatJoin_Kick(viewer: TclViewer)

## A Kick chat message that is not a command. Relays
## [signal Tentacle_Stream.OnChatMessage_Kick].
signal OnChatMessage_Kick(chat_message: TclStreamEvent_Kick_ChatMessage, viewer: TclViewer)

## A Kick chat command. Relays [signal Tentacle_Stream.OnChatCommand_Kick].
signal OnChatCommand_Kick(chat_message: TclStreamEvent_Kick_ChatMessage, viewer: TclViewer)

## A Kick chat message carrying emojis. Relays
## [signal Tentacle_Stream.OnChatMessageWithEmojis_Kick].
signal OnChatMessageWithEmojis_Kick(
	chat_message: TclStreamEvent_Kick_ChatMessage, viewer: TclViewer
)

## A Kick chat message carrying emotes. Relays
## [signal Tentacle_Stream.OnChatMessageWithEmotes_Kick].
signal OnChatMessageWithEmotes_Kick(
	chat_message: TclStreamEvent_Kick_ChatMessage, viewer: TclViewer
)

## A ban. Relays [signal Tentacle_Stream.OnBan_Anywhere].
signal OnBan_Anywhere(event: TclStreamEvent_Anywhere_Ban, viewer: TclViewer)

## A channel update, with no viewer. Relays [signal Tentacle_Stream.OnChannelUpdate_Anywhere].
signal OnChannelUpdate_Anywhere(event: TclStreamEvent_Anywhere_ChannelUpdate)

## A donation. Relays [signal Tentacle_Stream.OnDonation_Anywhere].
signal OnDonation_Anywhere(event: TclStreamEvent_Anywhere_Donation, viewer: TclViewer)

## A follow. Relays [signal Tentacle_Stream.OnFollow_Anywhere].
signal OnFollow_Anywhere(event: TclStreamEvent_Anywhere_Follow, viewer: TclViewer)

## A redemption. Relays [signal Tentacle_Stream.OnRedemption_Anywhere].
signal OnRedemption_Anywhere(event: TclStreamEvent_Anywhere_Redemption, viewer: TclViewer)

## A new subscription. Relays [signal Tentacle_Stream.OnSubscription_Anywhere].
signal OnSubscription_Anywhere(event: TclStreamEvent_Anywhere_Subscription, viewer: TclViewer)

## A gifted subscription. Relays [signal Tentacle_Stream.OnSubscriptionGift_Anywhere].
signal OnSubscriptionGift_Anywhere(
	event: TclStreamEvent_Anywhere_SubscriptionGift, viewer: TclViewer
)

## A renewed subscription. Relays [signal Tentacle_Stream.OnSubscriptionRenewal_Anywhere].
signal OnSubscriptionRenewal_Anywhere(
	event: TclStreamEvent_Anywhere_SubscriptionRenewal, viewer: TclViewer
)

## A Twitch raid the game closed. Relays [signal Tentacle_Stream.OnRaidEnded_Twitch].
signal OnRaidEnded_Twitch()

# --- Custom events and controls ----------------------------------------------

## A custom event. Relays [signal Tentacle_CustomEvents.OnCustomEvent].
signal OnCustomEvent(event: TclCustomEvent, viewer: TclViewer)

## The custom event definitions changed. Relays
## [signal Tentacle_CustomEvents.OnDefinitionsChanged].
signal OnDefinitionsChanged()

## An event for one of the game's custom controls. Relays
## [signal Tentacle_CustomControls.OnControlEvent].
signal OnControlEvent(handle: TentacleControlHandle, event: TclCustomControlEvent)

# --- Viewer properties -------------------------------------------------------

## The viewer-property registry loaded for the first time. Relays
## [signal Tentacle_ViewerProperties.OnInitialLoadComplete].
signal OnInitialLoadComplete()

## The viewer-property registry loaded. Relays
## [signal Tentacle_ViewerProperties.OnCollectionsRefreshed].
signal OnCollectionsRefreshed()

## A viewer's property value changed. Relays
## [signal Tentacle_ViewerProperties.OnViewerPropertyUpdated].
signal OnViewerPropertyUpdated(
	collection: TclViewerPropertyCollection,
	viewer: TclViewer,
	definition: TclViewerPropertyDefinition,
)

# --- Bot ---------------------------------------------------------------------

## The bot's command list changed. Relays [signal Tentacle_Bot.OnCommandsChanged].
signal OnCommandsChanged()

## Each connection this relay made: [source object, signal name, forwarding callable].
var _connections: Array[Array] = []


func _enter_tree() -> void:
	var runtime := TentacleRuntime.instance()
	if runtime == null:
		TentacleLog.warn(
			"a Tentacle event relay is in the scene but the addon's autoload is not "
			+ "installed, so it will never fire"
		)
		return
	for source: Object in [
		runtime,
		runtime.stream,
		runtime.viewers,
		runtime.custom_events,
		runtime.custom_controls,
		runtime.viewer_properties,
		runtime.bot,
	]:
		_relay_every_signal_of(source)


func _exit_tree() -> void:
	for connection in _connections:
		# The runtime can be gone already - a scene tearing down frees in its own order -
		# and a freed object has nothing left to disconnect.
		if not is_instance_valid(connection[0]):
			continue
		var source: Object = connection[0]
		if source.is_connected(connection[1], connection[2]):
			source.disconnect(connection[1], connection[2])
	_connections.clear()


## Connects every signal [param source]'s script declares to the same-named signal here.
func _relay_every_signal_of(source: Object) -> void:
	# Read off the script rather than listed by hand, so the relay forwards whatever the
	# surfaces declare; the test holds this node's own declarations to the same set.
	for entry in (source.get_script() as Script).get_script_signal_list():
		var signal_name := StringName(entry.get("name", ""))
		if not has_signal(signal_name):
			continue
		var forward := _forwarder((entry.get("args", []) as Array).size(), signal_name)
		source.connect(signal_name, forward)
		_connections.append([source, signal_name, forward])


## A callable that re-emits [param signal_name] here with [param arity] arguments.
##
## [method Callable.bind] appends its arguments after the ones the signal passes, so the
## name arrives last.
func _forwarder(arity: int, signal_name: StringName) -> Callable:
	match arity:
		0:
			return _forward_0.bind(signal_name)
		1:
			return _forward_1.bind(signal_name)
		2:
			return _forward_2.bind(signal_name)
	return _forward_3.bind(signal_name)


func _forward_0(signal_name: StringName) -> void:
	emit_signal(signal_name)


func _forward_1(first: Variant, signal_name: StringName) -> void:
	emit_signal(signal_name, first)


func _forward_2(first: Variant, second: Variant, signal_name: StringName) -> void:
	emit_signal(signal_name, first, second)


func _forward_3(first: Variant, second: Variant, third: Variant, signal_name: StringName) -> void:
	emit_signal(signal_name, first, second, third)
