class_name TclDataTemporaryReason

## Why nothing Tentacle keeps is saved this session.
##
## Read it from [member TclDataStatus.reason], through [member TentacleRuntime.data_status].

# Named after Unreal's ETclDataTemporaryReason minus its prefix. Read by hand from the
# welcome's dataStatus.reason ("newerVersion", "openFailed", "inUse", or "noDataFolder"),
# which Tentacle sets only when the state is temporary; a reason a newer Tentacle adds
# reads as OPEN_FAILED (TclDataStatus.parse).

enum Value {
	## Not temporary: what Tentacle keeps is saved, or Tentacle didn't say.
	NONE,
	## A newer version of Tentacle last used the data folder, so this version leaves it as
	## it is.
	NEWER_VERSION,
	## The data folder couldn't be opened or read.
	OPEN_FAILED,
	## Another page in the same web browser is using the data.
	IN_USE,
	## Tentacle was started without a data folder.
	NO_DATA_FOLDER,
}
