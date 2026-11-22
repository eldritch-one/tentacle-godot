class_name TclDataStatus
extends RefCounted

## Whether what Tentacle keeps, such as sign-ins, viewers, and their values, is saved, as
## Tentacle said when the session opened.
##
## When Tentacle can't use its data folder, because a newer version of Tentacle last used
## it or it couldn't be opened, it still runs, but keeps everything in memory, so nothing
## is saved this session. Read it from [member TentacleRuntime.data_status], or follow it
## through [signal TentacleRuntime.OnDataStatusChanged].

# Unreal's FTclDataStatus. Read by hand from the Session_Welcome's dataStatus, as the type
# generator leaves TentacleDataStatusJson to each engine. The sentences in message are the
# core's own (DataStatus::message in crates/tentacle-core/src/data_status.rs), character
# for character, so a developer reads the same words in the core's log, the engine's
# output, and every plugin.

## Whether it is saved. [constant TclDataState.Value.NOT_REPORTED] until a session opens,
## and when Tentacle doesn't say.
var state: TclDataState.Value = TclDataState.Value.NOT_REPORTED

## Why nothing is saved, when [member state] is [constant TclDataState.Value.TEMPORARY], and
## [constant TclDataTemporaryReason.Value.NONE] otherwise.
var reason: TclDataTemporaryReason.Value = TclDataTemporaryReason.Value.NONE

## The folder Tentacle keeps its data in, or empty when Tentacle didn't name one.
var data_folder: String = ""

## What went wrong, in the words of whatever refused, when the data couldn't be used. Empty
## otherwise.
var detail: String = ""

## True when nothing Tentacle keeps is saved this session. False while
## [member state] is [constant TclDataState.Value.NOT_REPORTED].
var is_temporary: bool:
	get:
		return state == TclDataState.Value.TEMPORARY

## The sentence Tentacle writes to the output when nothing is saved: what happened, in which
## folder, and what to do about it. Empty unless [member is_temporary].
var message: String:
	get:
		if not is_temporary:
			return ""
		var data: String = "Tentacle's data in %s" % data_folder if not data_folder.is_empty() else "Tentacle's data"
		match reason:
			TclDataTemporaryReason.Value.NEWER_VERSION:
				return (
					data
					+ " was last used by a newer version of Tentacle, so this version can't use it, and nothing will "
					+ "be saved this session. Update Tentacle, or move or restore the data folder."
				)
			TclDataTemporaryReason.Value.IN_USE:
				return (
					data
					+ " is in use by another page, so nothing will be saved this session. Close the other page, "
					+ "then start again."
				)
			TclDataTemporaryReason.Value.NO_DATA_FOLDER:
				return "Tentacle has no data folder, so nothing will be saved this session."
		# OPEN_FAILED, and a temporary status with no reason, which reads the same.
		var cause: String = " (%s)" % detail if not detail.is_empty() else ""
		return (
			data
			+ " couldn't be opened"
			+ cause
			+ ", so nothing will be saved this session. Check the data folder, or move or restore it."
		)


## Reads the [code]dataStatus[/code] a session's welcome carries. Anything but a JSON object,
## an absent status included, reads as [constant TclDataState.Value.NOT_REPORTED], never as
## temporary, and so does a state this version doesn't know.
static func parse(json: Variant) -> TclDataStatus:
	var out := TclDataStatus.new()
	if not TclJson.is_object(json):
		return out
	var object := TclJson.as_dictionary(json)
	out.state = _state_from_wire(TclJson.as_string(TclJson.read_value(object, "state")))
	if out.state == TclDataState.Value.NOT_REPORTED:
		# Nothing of a state this version cannot read is kept, as with no status at all.
		return out
	if out.state == TclDataState.Value.TEMPORARY:
		out.reason = _reason_from_wire(TclJson.as_string(TclJson.read_value(object, "reason")))
	out.data_folder = TclJson.as_string(TclJson.read_value(object, "dataFolder"))
	out.detail = TclJson.as_string(TclJson.read_value(object, "detail"))
	return out


## Whether [param other] says exactly the same: the same state, reason, folder, and detail.
func equals(other: TclDataStatus) -> bool:
	return (
		other != null
		and state == other.state
		and reason == other.reason
		and data_folder == other.data_folder
		and detail == other.detail
	)


# A state a newer Tentacle adds is one this version cannot read, so it is not reported
# rather than guessed at.
static func _state_from_wire(wire: String) -> TclDataState.Value:
	match wire:
		"saved":
			return TclDataState.Value.SAVED
		"temporary":
			return TclDataState.Value.TEMPORARY
	return TclDataState.Value.NOT_REPORTED


# Read only for a temporary status, which always has a reason: one a newer Tentacle adds,
# or none at all, reads as the data not opening, the general case.
static func _reason_from_wire(wire: String) -> TclDataTemporaryReason.Value:
	match wire:
		"newerVersion":
			return TclDataTemporaryReason.Value.NEWER_VERSION
		"inUse":
			return TclDataTemporaryReason.Value.IN_USE
		"noDataFolder":
			return TclDataTemporaryReason.Value.NO_DATA_FOLDER
	return TclDataTemporaryReason.Value.OPEN_FAILED
