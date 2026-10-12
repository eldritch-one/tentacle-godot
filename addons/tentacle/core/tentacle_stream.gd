class_name Tentacle_Stream
extends TclStreamPlatformEvents

## Stream events, chat, and the game's own chat messages.
##
## Every Twitch and Kick event kind has a **signal of its own**, handing its handler that
## kind's own type, so there is nothing to cast:
##
## [codeblock]
## Tentacle.stream.OnCheer_Twitch.connect(_on_cheer)
##
## func _on_cheer(event: TclStreamEvent_Twitch_Cheer, viewer: TclViewer) -> void:
##     print("%s cheered %d bits" % [viewer.display_name, event.bits])
## [/codeblock]
##
## Those per-kind signals ([signal TclStreamPlatformEvents.OnCheer_Twitch],
## [signal TclStreamPlatformEvents.OnChannelFollowed_Kick] and the rest) are declared on
## the generated base, [TclStreamPlatformEvents]. Chat has four per platform, declared
## here: [signal OnChatMessage_Twitch], [signal OnChatCommand_Twitch],
## [signal OnChatMessageWithEmojis_Twitch] and [signal OnChatMessageWithEmotes_Twitch],
## and the same four for Kick. The **cross-platform signals** -
## [signal OnChatMessage_Anywhere], [signal OnDonation_Anywhere],
## [signal OnFollow_Anywhere] and the rest - hand over one view of an event from either
## platform, for a game that treats a Twitch follow and a Kick follow alike.
## [signal OnEvent_Twitch] and [signal OnEvent_Kick] carry every event from one
## platform, and [signal OnEvent_Anywhere] every event at all, including kinds this
## version has no signal for yet.
##
## For one event, the signals fire in this order: [signal OnEvent_Anywhere], then
## [signal OnEvent_Twitch] or [signal OnEvent_Kick], then the event's own signal (for a
## chat message, its platform's message or command signal and then its emoji and emote
## signals), then the cross-platform signal for its kind (for a chat message, the same
## split again across platforms). A game listening at two levels hears the general one
## first.
##
## Events are de-duplicated by id, because a reconnect replays them.

# Unreal's UTentacle_Stream and Unity's Tentacle_Stream: the signal names, their payload
# types, where a viewer is passed and the firing order are Unreal's, delegate for
# delegate, so a developer moving between engines connects the same events. The owner
# chose Unreal's per-kind strictness for every engine; it also spares GDScript the cast
# its type tests would need, since `if e is TclStreamEvent_Twitch_Cheer` does not narrow
# `e`. The per-kind signals live on a generated base because a generator test holds them
# to Unreal's header, and the chat ones are hand-written here, as Unreal's are, because
# they split one event over several signals.
#
# Two behaviours the whole surface depends on, both handled by TentacleClient: events
# are de-duplicated by id; and the viewer is resolved into the cache after
# de-duplication, because a replayed event carries an older snapshot than the cache
# already holds.

## The longest chat message Tentacle will send.
const CHAT_MESSAGE_MAX_LENGTH: int = 500

# --- Every event -------------------------------------------------------------

## Every stream event, whatever its kind or platform. Fires first, before any other
## signal for the same event.
signal OnEvent_Anywhere(event: TclStreamEventBase, viewer: TclViewer)

## Every Twitch event. Fires after [signal OnEvent_Anywhere].
signal OnEvent_Twitch(event: TclStreamEvent_Twitch_Base, viewer: TclViewer)

## Every Kick event. Fires after [signal OnEvent_Anywhere].
signal OnEvent_Kick(event: TclStreamEvent_Kick_Base, viewer: TclViewer)

# --- Chat --------------------------------------------------------------------

## A viewer joined chat, on either platform. Fires right after
## [signal OnChatJoin_Twitch] or [signal OnChatJoin_Kick].
signal OnChatJoin_Anywhere(viewer: TclViewer)

## A chat message that is **not** a command.
signal OnChatMessage_Anywhere(chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer)

## A chat message the app classified as a command.
##
## A command does **not** also raise [signal OnChatMessage_Anywhere], so a game can
## listen to one without filtering the other back out. A message can raise neither:
## one the streamer wired a custom event to arrives as that custom event instead,
## and no chat signal is raised for it.
signal OnChatCommand_Anywhere(chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer)

## A chat message carrying emojis, raised **in addition to**
## [signal OnChatMessage_Anywhere] or [signal OnChatCommand_Anywhere].
signal OnChatMessageWithEmojis_Anywhere(
	chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer
)

## A chat message carrying emotes, raised **in addition to**
## [signal OnChatMessage_Anywhere] or [signal OnChatCommand_Anywhere].
signal OnChatMessageWithEmotes_Anywhere(
	chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer
)

# --- Chat on one platform ----------------------------------------------------

# Hand-written rather than generated, as Unreal's are: each chat message is split over
# four signals, and a join is not a stream event at all. The split is decided exactly as
# the cross-platform one is, from the event's cross-platform view, and a platform's own
# signals fire before the cross-platform ones.

## A viewer joined your Twitch chat. Fires just before [signal OnChatJoin_Anywhere].
signal OnChatJoin_Twitch(viewer: TclViewer)

## A Twitch chat message that is **not** a command. Fires before
## [signal OnChatMessage_Anywhere].
signal OnChatMessage_Twitch(chat_message: TclStreamEvent_Twitch_ChatMessage, viewer: TclViewer)

## A Twitch chat message the app classified as a command. A command does **not** also
## raise [signal OnChatMessage_Twitch]. Fires before [signal OnChatCommand_Anywhere].
signal OnChatCommand_Twitch(chat_message: TclStreamEvent_Twitch_ChatMessage, viewer: TclViewer)

## A Twitch chat message carrying emojis, raised **in addition to**
## [signal OnChatMessage_Twitch] or [signal OnChatCommand_Twitch].
signal OnChatMessageWithEmojis_Twitch(
	chat_message: TclStreamEvent_Twitch_ChatMessage, viewer: TclViewer
)

## A Twitch chat message carrying emotes, raised **in addition to**
## [signal OnChatMessage_Twitch] or [signal OnChatCommand_Twitch].
signal OnChatMessageWithEmotes_Twitch(
	chat_message: TclStreamEvent_Twitch_ChatMessage, viewer: TclViewer
)

## A viewer joined your Kick chat. Fires just before [signal OnChatJoin_Anywhere].
signal OnChatJoin_Kick(viewer: TclViewer)

## A Kick chat message that is **not** a command. Fires before
## [signal OnChatMessage_Anywhere].
signal OnChatMessage_Kick(chat_message: TclStreamEvent_Kick_ChatMessage, viewer: TclViewer)

## A Kick chat message the app classified as a command. A command does **not** also
## raise [signal OnChatMessage_Kick]. Fires before [signal OnChatCommand_Anywhere].
signal OnChatCommand_Kick(chat_message: TclStreamEvent_Kick_ChatMessage, viewer: TclViewer)

## A Kick chat message carrying emojis, raised **in addition to**
## [signal OnChatMessage_Kick] or [signal OnChatCommand_Kick].
signal OnChatMessageWithEmojis_Kick(
	chat_message: TclStreamEvent_Kick_ChatMessage, viewer: TclViewer
)

## A Kick chat message carrying emotes, raised **in addition to**
## [signal OnChatMessage_Kick] or [signal OnChatCommand_Kick].
signal OnChatMessageWithEmotes_Kick(
	chat_message: TclStreamEvent_Kick_ChatMessage, viewer: TclViewer
)

# --- Cross-platform views ----------------------------------------------------

## A viewer was banned or timed out, on either platform.
signal OnBan_Anywhere(event: TclStreamEvent_Anywhere_Ban, viewer: TclViewer)

## The channel's title, category, or similar changed.
##
## Carries **no viewer**: it describes the channel, not a person.
signal OnChannelUpdate_Anywhere(event: TclStreamEvent_Anywhere_ChannelUpdate)

## A donation, on either platform.
signal OnDonation_Anywhere(event: TclStreamEvent_Anywhere_Donation, viewer: TclViewer)

## A new follower, on either platform.
signal OnFollow_Anywhere(event: TclStreamEvent_Anywhere_Follow, viewer: TclViewer)

## A channel-points or reward redemption.
signal OnRedemption_Anywhere(event: TclStreamEvent_Anywhere_Redemption, viewer: TclViewer)

## A new subscription.
signal OnSubscription_Anywhere(event: TclStreamEvent_Anywhere_Subscription, viewer: TclViewer)

## A gifted subscription.
signal OnSubscriptionGift_Anywhere(
	event: TclStreamEvent_Anywhere_SubscriptionGift, viewer: TclViewer
)

## A renewed subscription.
signal OnSubscriptionRenewal_Anywhere(
	event: TclStreamEvent_Anywhere_SubscriptionRenewal, viewer: TclViewer
)

# --- Raids -------------------------------------------------------------------

## A Twitch raid the game closed with [method end_raid_twitch].
##
## Twitch sends no "raid over" event, so the game decides when the window is done.
signal OnRaidEnded_Twitch()

# Unreal's bIsTwitchRaidOngoing is a read-only UPROPERTY rather than a function, so this is
# a property too.
## True while a Twitch raid the game has not closed is in progress. Read-only: a raid
## opens when Twitch reports one and closes with [method end_raid_twitch].
var is_twitch_raid_ongoing: bool:
	get:
		return _raid_ongoing

var _raid_ongoing: bool = false
var _session: TentacleSession = null
var _rpc: TentacleRpc = null


func _init(session: TentacleSession = null, rpc: TentacleRpc = null) -> void:
	_session = session
	_rpc = rpc


## Points this surface at a different RPC transport. The [code]Tentacle[/code] autoload
## calls this itself, rebinding the surface in place, so signal connections a game made
## earlier keep working.
func bind_rpc(rpc: TentacleRpc) -> void:
	# Exists so the engine layer can supply a real HTTP client once its node is in the
	# tree without replacing this object. Rebuilding it instead would silently drop every
	# signal connection made before then - which is exactly when a game subscribes, since
	# Node._init and Node._ready both run before the addon's own Node._ready has
	# necessarily finished wiring itself up.
	_rpc = rpc


## Closes the current Twitch raid window, raising [signal OnRaidEnded_Twitch].
##
## Does nothing when no raid is ongoing, so calling it defensively is free.
func end_raid_twitch() -> void:
	if not _raid_ongoing:
		return
	_raid_ongoing = false
	OnRaidEnded_Twitch.emit()


# --- Sending -----------------------------------------------------------------

## Sends a chat message.
##
## Validated locally: an empty message and one over
## [constant CHAT_MESSAGE_MAX_LENGTH] are refused with a log line rather than sent
## for the app to reject. Returns false when the message was refused.
func send_chat_message(
	message: String,
	target: TclChatSendTarget.Value = TclChatSendTarget.Value.ALL_CONNECTED,
	is_bot: bool = false,
) -> bool:
	return _send_chat(message, target, is_bot, "")


## Sends a chat message as a reply to one viewer.
##
## The **only** public way to address a viewer: [method send_chat_message]
## deliberately takes no viewer id, so there is one path rather than two and the
## guards above cannot be bypassed.
func send_chat_message_to_viewer(
	viewer: TclViewer,
	message: String,
	target: TclChatSendTarget.Value = TclChatSendTarget.Value.ALL_CONNECTED,
	is_bot: bool = false,
) -> bool:
	if viewer == null or viewer.viewer_id.is_empty():
		TentacleLog.error("send_chat_message_to_viewer needs a viewer")
		return false
	return _send_chat(message, target, is_bot, viewer.viewer_id)


# --- Subathon counters (Twitch-only) -----------------------------------------

## Fetches the Twitch subathon subscription counter.
##
## [param on_complete] is called once with a [TclSubathonStats_Subscriptions], or with
## null when the fetch failed, so a caller always hears back:
##
## [codeblock]
## Tentacle.stream.fetch_twitch_subathon_subscriptions(
##     func(stats: TclSubathonStats_Subscriptions) -> void:
##         if stats:
##             label.text = "%d / %d subs" % [stats.count, stats.goal]
## )
## [/codeblock]
func fetch_twitch_subathon_subscriptions(on_complete: Callable) -> void:
	_fetch_subathon("subathonStats.subs", TclSubathonStats_Subscriptions.parse, on_complete)


## Fetches the Twitch subathon gifted-subscription counter.
##
## [param on_complete] is called once with a [TclSubathonStats_GiftedSubscriptions], or
## with null when the fetch failed.
func fetch_twitch_subathon_gifted_subscriptions(on_complete: Callable) -> void:
	_fetch_subathon("subathonStats.giftedSubs", TclSubathonStats_GiftedSubscriptions.parse, on_complete)


## Fetches the Twitch subathon donation counter, in dollars.
##
## [param on_complete] is called once with a [TclSubathonStats_Donations], or with null
## when the fetch failed.
func fetch_twitch_subathon_donations(on_complete: Callable) -> void:
	_fetch_subathon("subathonStats.donations", TclSubathonStats_Donations.parse, on_complete)


# --- Inbound routing ---------------------------------------------------------

## Routes one [code]Stream_ChatJoin[/code] frame.
func handle_chat_join(viewer: TclViewer) -> void:
	if viewer == null:
		return
	# The frame names no platform, so the viewer's profiles say which chat they joined,
	# Twitch's asked first, as Unreal's HandleMsg_ChatJoin does. The viewer was just
	# refreshed from the frame's own snapshot, so these are the frame's profiles.
	if viewer.twitch != null:
		OnChatJoin_Twitch.emit(viewer)
	elif viewer.kick != null:
		OnChatJoin_Kick.emit(viewer)
	OnChatJoin_Anywhere.emit(viewer)


## Routes one [code]Stream_Event[/code] frame that has already been de-duplicated.
func handle_event(stream_event: TclStreamEventBase, viewer: TclViewer) -> void:
	if stream_event == null:
		return

	OnEvent_Anywhere.emit(stream_event, viewer)

	if stream_event is TclStreamEvent_Twitch_Base:
		OnEvent_Twitch.emit(stream_event as TclStreamEvent_Twitch_Base, viewer)
	elif stream_event is TclStreamEvent_Kick_Base:
		OnEvent_Kick.emit(stream_event as TclStreamEvent_Kick_Base, viewer)
	else:
		# A platform this version predates: the catch-all above is all it has.
		return

	var view := _anywhere_view(stream_event)

	if stream_event is TclStreamEvent_Twitch_ChatMessage:
		_emit_platform_chat(
			stream_event, view as TclStreamEvent_Anywhere_ChatMessage, viewer,
			OnChatMessage_Twitch, OnChatCommand_Twitch,
			OnChatMessageWithEmojis_Twitch, OnChatMessageWithEmotes_Twitch,
		)
		return
	if stream_event is TclStreamEvent_Kick_ChatMessage:
		_emit_platform_chat(
			stream_event, view as TclStreamEvent_Anywhere_ChatMessage, viewer,
			OnChatMessage_Kick, OnChatCommand_Kick,
			OnChatMessageWithEmojis_Kick, OnChatMessageWithEmotes_Kick,
		)
		return

	# Opened before the raid's own signal fires, as Unreal sets bIsTwitchRaidOngoing, so
	# a handler of OnRaid_Twitch already sees the window open.
	if stream_event is TclStreamEvent_Twitch_Raid:
		_raid_ongoing = true
	if not _emit_platform_event(stream_event, viewer):
		# A kind this version predates, which Unreal logs at the same point.
		TentacleLog.info(
			'no signal of its own for the stream event kind "%s"; only the catch-alls carried it'
			% _wire_type_of(stream_event)
		)
	_emit_anywhere(view, viewer)


# --- Internals ---------------------------------------------------------------

## The event's cross-platform view, or null when its kind has none.
##
## The view is reachable from the concrete event rather than from the base, and each
## call rebuilds it from the retained payload, so it is asked for once per event.
static func _anywhere_view(stream_event: TclStreamEventBase) -> TclStreamEventAnywhereBase:
	if not stream_event.has_method("get_anywhere_event"):
		return null
	var view: Variant = stream_event.call("get_anywhere_event")
	return view as TclStreamEventAnywhereBase if view is TclStreamEventAnywhereBase else null


## The wire [code]$type[/code] an event arrived with, for the log.
##
## Read off the payload the event retained, the one place an unrecognised type survives:
## the typed [code]type[/code] enum reads an unknown wire value as its first member.
static func _wire_type_of(stream_event: TclStreamEventBase) -> String:
	return TclJson.as_string(TclJson.read_value(stream_event._retained_payload, "$type"))


## Raises one platform's chat signals for [param chat_message], then the cross-platform
## ones, in Unreal's order: the platform's message or command, its emoji and emote
## signals, and then the same split for [param view].
##
## Command or message is the cross-platform view's command, and emoji and emote are its
## maps, exactly as Unreal's DispatchChatMessage_Twitch and _Kick decide; without a view
## a message counts as a plain one.
func _emit_platform_chat(
	chat_message: TclStreamEventBase,
	view: TclStreamEvent_Anywhere_ChatMessage,
	viewer: TclViewer,
	on_message: Signal,
	on_command: Signal,
	on_emojis: Signal,
	on_emotes: Signal,
) -> void:
	if view != null and not TclJson.as_string(view.command).is_empty():
		on_command.emit(chat_message, viewer)
	else:
		on_message.emit(chat_message, viewer)
	if view != null and not view.emojis.is_empty():
		on_emojis.emit(chat_message, viewer)
	if view != null and not view.emotes.is_empty():
		on_emotes.emit(chat_message, viewer)
	if view != null:
		_emit_chat(view, viewer)


## Raises whichever cross-platform signal [param view] belongs to, if any.
##
## Asks each view type in turn instead of inspecting a discriminant string. An event with
## no cross-platform view has a null [param view] and raises nothing here.
func _emit_anywhere(view: TclStreamEventAnywhereBase, viewer: TclViewer) -> void:
	if view == null:
		return

	if view is TclStreamEvent_Anywhere_Ban:
		OnBan_Anywhere.emit(view as TclStreamEvent_Anywhere_Ban, viewer)
		return
	if view is TclStreamEvent_Anywhere_ChannelUpdate:
		# No viewer: a channel update describes the channel, not a person.
		OnChannelUpdate_Anywhere.emit(view as TclStreamEvent_Anywhere_ChannelUpdate)
		return
	if view is TclStreamEvent_Anywhere_Donation:
		OnDonation_Anywhere.emit(view as TclStreamEvent_Anywhere_Donation, viewer)
		return
	if view is TclStreamEvent_Anywhere_Follow:
		OnFollow_Anywhere.emit(view as TclStreamEvent_Anywhere_Follow, viewer)
		return
	if view is TclStreamEvent_Anywhere_Redemption:
		OnRedemption_Anywhere.emit(view as TclStreamEvent_Anywhere_Redemption, viewer)
		return
	# Gift and renewal are checked before the plain subscription: both extend it on
	# some platforms, so the general test would swallow the specific ones.
	if view is TclStreamEvent_Anywhere_SubscriptionGift:
		OnSubscriptionGift_Anywhere.emit(view as TclStreamEvent_Anywhere_SubscriptionGift, viewer)
		return
	if view is TclStreamEvent_Anywhere_SubscriptionRenewal:
		OnSubscriptionRenewal_Anywhere.emit(view as TclStreamEvent_Anywhere_SubscriptionRenewal, viewer)
		return
	if view is TclStreamEvent_Anywhere_Subscription:
		OnSubscription_Anywhere.emit(view as TclStreamEvent_Anywhere_Subscription, viewer)


## Raises the command/message split, plus the emoji and emote events alongside.
func _emit_chat(chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer) -> void:
	if TclJson.as_string(chat_message.command).is_empty():
		OnChatMessage_Anywhere.emit(chat_message, viewer)
	else:
		OnChatCommand_Anywhere.emit(chat_message, viewer)

	# Raised in addition to whichever of the two fired above, never instead of it.
	if not chat_message.emojis.is_empty():
		OnChatMessageWithEmojis_Anywhere.emit(chat_message, viewer)
	if not chat_message.emotes.is_empty():
		OnChatMessageWithEmotes_Anywhere.emit(chat_message, viewer)


func _send_chat(
	message: String,
	target: TclChatSendTarget.Value,
	is_bot: bool,
	viewer_id: String,
) -> bool:
	if message.strip_edges().is_empty():
		TentacleLog.warn("refusing to send an empty chat message")
		return false
	if message.length() > CHAT_MESSAGE_MAX_LENGTH:
		TentacleLog.warn(
			"refusing to send a chat message of %d characters; the limit is %d"
			% [message.length(), CHAT_MESSAGE_MAX_LENGTH]
		)
		return false
	if _session == null:
		return false

	var payload: Dictionary = {"message": message}
	# Every field beyond the message is optional, and an absent platform means every
	# connected platform rather than none.
	var platform := TclChatSendTarget.to_wire(target)
	if not platform.is_empty():
		payload["platform"] = platform
	if is_bot:
		payload["isBot"] = true
	if not viewer_id.is_empty():
		payload["viewerId"] = viewer_id

	_session.send("Stream_SendChatMessage", payload)
	return true


# Unreal's subathon completion delegates carry the three numbers; Unity's fetches return
# the generated stats type, and so does this, so the unlocks and top viewers the server
# sends reach a game too.
## Runs one subathon query, parsing the tRPC result with [param parse] - one of the
## generated [code]TclSubathonStats_*[/code] parsers - and handing [param on_complete]
## what it made, or null when the fetch failed.
func _fetch_subathon(procedure: String, parse: Callable, on_complete: Callable) -> void:
	if not on_complete.is_valid():
		return
	if _rpc == null:
		on_complete.call(null)
		return
	_rpc.call_procedure(
		procedure,
		true,
		"",
		func(success: bool, _status: int, body: String, error: String) -> void:
			if not success:
				TentacleLog.info("could not fetch %s: %s" % [procedure, error])
				on_complete.call(null)
				return
			var parsed := TclJson.parse_text(body)
			if not TclJson.is_object(parsed):
				on_complete.call(null)
				return
			# tRPC wraps a query result as {result: {data: ...}}.
			var data: Variant = TclJson.read_value(
				TclJson.read_object(TclJson.as_dictionary(parsed), "result"), "data"
			)
			on_complete.call(parse.call(data))
	)
