class_name Tentacle_YouTube
extends TclYouTubePlatformEvents

## YouTube on its own: every message in a live stream's chat, one signal per kind, and the
## call that addresses YouTube alone, each named as YouTube's own documentation names it
## (a textMessageEvent is [code]OnTextMessage[/code] here). Reached as
## [code]Tentacle.youtube[/code].
##
## Every YouTube event kind has a **signal of its own**, handing its handler that kind's
## own type, so there is nothing to cast:
##
## [codeblock]
## Tentacle.youtube.OnSuperChat.connect(_on_super_chat)
##
## func _on_super_chat(event: TclStreamEvent_YouTube_SuperChat, viewer: TclViewer) -> void:
##     var amount := event.snippet.super_chat_details.amount_display_string
##     print("%s sent %s" % [viewer.display_name, amount])
## [/codeblock]
##
## Those per-kind signals ([signal TclYouTubePlatformEvents.OnSuperChat] and the rest) are
## declared on the generated base, [TclYouTubePlatformEvents]. A YouTube chat message is
## one of them, [signal TclYouTubePlatformEvents.OnTextMessage], raised for every message,
## commands included.
##
## The [code]Tentacle[/code] autoload itself carries the cross-platform side, in
## Tentacle's own words: [signal TentacleRuntime.OnDonation] for a Super Chat or a Super
## Sticker, the chat split into [signal TentacleRuntime.OnChatMessage] and
## [signal TentacleRuntime.OnChatCommand], the catch-all
## [signal TentacleRuntime.OnStreamEvent], and [method TentacleRuntime.send_chat_message]
## to every connected platform. Listen here for what only YouTube has, or to react to
## YouTube alone. For one YouTube event, the autoload's
## [signal TentacleRuntime.OnStreamEvent] fires first, then the event's own signal here,
## then the event's cross-platform signal on the autoload.
##
## YouTube has no requests of its own beyond [method send_chat_message].

# Unreal's UTentacle_YouTube, delegate for delegate, as Tentacle_Twitch is Unreal's
# UTentacle_Twitch; see there for why TentacleClient rather than this surface raises the
# cross-platform signal. No RPC: the Twitch and Kick surfaces hold one for their generated
# API requests, and the platform API catalog has no YouTube endpoints.

## The longest message [method send_chat_message] accepts: YouTube's own limit, shorter
## than [constant TentacleClient.CHAT_MESSAGE_MAX_LENGTH].
const CHAT_MESSAGE_MAX_LENGTH: int = 200

var _chat: TentacleChatSender = null


func _init(chat: TentacleChatSender = null) -> void:
	_chat = chat


# --- Sending -----------------------------------------------------------------

## Sends a message to the live stream's YouTube chat. It goes out as the streamer, since
## YouTube has no bot identity, and only while a stream with a chat is live. To send on
## every connected platform at once, use [method TentacleRuntime.send_chat_message]
## instead.
##
## Fire-and-forget: a message YouTube refuses shows in Tentacle's log rather than here. An
## empty message and one over [constant CHAT_MESSAGE_MAX_LENGTH] are refused with a log
## line rather than sent for the app to reject. Returns false when the message was
## refused.
func send_chat_message(message: String) -> bool:
	if _chat == null:
		return false
	return _chat.send_youtube(message)


# --- Inbound routing -----------------------------------------------------------

## Raises the event's own signal on this surface. [TentacleClient] calls this once per
## YouTube event, after de-duplication, after resolving the viewer, and after its own
## [signal TentacleClient.OnStreamEvent]; a game has no reason to.
func handle_event(stream_event: TclStreamEvent_YouTube_Base, viewer: TclViewer) -> void:
	if stream_event == null:
		return
	if not _emit_platform_event(stream_event, viewer):
		# A kind this version predates, which Unreal logs at the same point.
		TentacleLog.info(
			'no YouTube signal of its own for the stream event kind "%s"; only the catch-all carried it'
			% TclJson.as_string(TclJson.read_value(stream_event._retained_payload, "$type"))
		)
