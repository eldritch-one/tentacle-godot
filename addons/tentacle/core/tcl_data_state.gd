class_name TclDataState

## Whether what Tentacle keeps, such as sign-ins, viewers, and their values, is saved.
##
## Read it from [member TclDataStatus.state], through [member TentacleRuntime.data_status].

# Named after Unreal's ETclDataState minus its prefix. Read by hand from the welcome's
# dataStatus.state ("saved" or "temporary"); NOT_REPORTED is this side's own, for a
# Tentacle that has not said, so an absent status never reads as TEMPORARY.

enum Value {
	## Not known: no session has opened yet, or Tentacle didn't say.
	NOT_REPORTED,
	## Saved in Tentacle's data folder, so it's still there next time.
	SAVED,
	## Kept in memory only, so nothing is saved this session.
	TEMPORARY,
}
