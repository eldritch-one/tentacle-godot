class_name TclChatSendTarget

## Which platform a chat message the game sends should go to.
##
## Pass a [enum Value] member to [method Tentacle_Stream.send_chat_message] or
## [method Tentacle_Stream.send_chat_message_to_viewer].

# An enum rather than a platform string, matching Unity's TclChatSendTarget and
# Unreal's ETclChatSendTarget, member for member: a free string is a typo waiting to
# happen, and it gives a GDScript author no autocomplete and a graph tool nothing to
# offer as a choice.

enum Value {
	## Every platform Tentacle is currently connected to.
	ALL_CONNECTED,
	## Twitch only.
	TWITCH,
	## Kick only.
	KICK,
}


## The wire value, or an empty String for [constant Value.ALL_CONNECTED].
##
## The app reads an absent platform as "every connected platform", so the default
## target sends no platform field at all rather than a value meaning "all".
static func to_wire(value: Value) -> String:
	match value:
		Value.TWITCH:
			return "twitch"
		Value.KICK:
			return "kick"
	return ""
