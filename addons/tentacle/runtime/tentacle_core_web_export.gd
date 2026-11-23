class_name TentacleCoreWebExport
extends RefCounted

## Puts the Tentacle core in a web export that runs it, for [TentacleExportPlugin]: the core
## built for web pages, with its license files, in a [code]TentacleCore/[/code] folder
## beside the export's [code].html[/code] file, where [TentacleBrowserCore] loads it from.
##
## The same rule as the GDExtension's ([TentacleCoreExportFilter]): an export carries it
## when its Build Mode is Embedded, or when
## [code]tentacle/embedded/include_core_in_paired_builds[/code] asks for it, and otherwise
## carries none of it, the license files included. A web export never carries the
## GDExtension, which a browser can't load.

# The files are copied beside the page rather than added to the export's .pck, because a
# page fetches the core by URL and nothing in a pack has one. They are copied once the
# export has written its files, as the license files of a Windows or Linux export are
# (TentacleCoreLicenseExport). They come from addons/tentacle_embedded/web/, which
# `just godot::browser-core` installs and the addon's archive ships, with a .gdignore so the
# editor never imports its WebAssembly and no export packs it.
#
# This is a RefCounted of its own because Godot lets only the editor instantiate an
# EditorExportPlugin, so the tests drive this instead.

## Where the addon keeps the core built for web pages.
const SOURCE_FOLDER: String = "res://addons/tentacle_embedded/web"

## The files the core needs to run: the module, and the WebAssembly beside it.
const CORE_FILES: PackedStringArray = ["tentacle_wasm.js", "tentacle_wasm_bg.wasm"]

## The license files that go with every copy of the core.
const LICENSE_FILES: PackedStringArray = ["TENTACLE-CORE-LICENSE.md", "THIRD-PARTY-NOTICES.txt"]

var _source: String = SOURCE_FOLDER
var _target: String = ""


## A step that copies the core from [param source], which a test points elsewhere.
func _init(source: String = SOURCE_FOLDER) -> void:
	_source = source


## Starts an export with [param features] to [param path], as
## [method EditorExportPlugin._export_begin] does, which carries the core when
## [param ships] says so.
func begin(features: PackedStringArray, path: String, ships: bool) -> void:
	_target = ""
	if ships and features.has("web") and path.get_extension().to_lower() == "html":
		_target = path.get_base_dir().path_join(TentacleBrowserCore.FOLDER)


## Ends the export, as [method EditorExportPlugin._export_end] does: copies the core and
## its license files beside the page, replacing what an earlier export left there, and
## returns the files it wrote. Reports an error, and writes nothing, when the addon holds no
## core for web pages.
func end() -> PackedStringArray:
	var written := PackedStringArray()
	var target := _target
	_target = ""
	if target.is_empty():
		return written

	var missing := PackedStringArray()
	for file_name in CORE_FILES:
		if not FileAccess.file_exists(_source.path_join(file_name)):
			missing.append(file_name)
	if not missing.is_empty():
		push_error(
			"Tentacle: this web export runs Tentacle in Embedded mode, but the addon holds no core for web pages (%s missing from %s), so Embedded mode can't start in it. Reinstall the Tentacle addon."
			% [", ".join(missing), _source]
		)
		return written
	for file_name in LICENSE_FILES:
		if not FileAccess.file_exists(_source.path_join(file_name)):
			push_warning(
				"Tentacle: %s is missing from %s, so the export carries Tentacle's core without it. Reinstall the Tentacle addon."
				% [file_name, _source]
			)

	_remove(target)
	_copy(_source, target, written)
	return written


## Copies the folder [param from] to [param to], noting each file in [param written].
static func _copy(from: String, to: String, written: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file_name in DirAccess.get_files_at(from):
		if file_name == ".gdignore":
			continue
		var destination := to.path_join(file_name)
		var error := DirAccess.copy_absolute(ProjectSettings.globalize_path(from.path_join(file_name)), ProjectSettings.globalize_path(destination))
		if error == OK:
			written.append(destination)
		else:
			push_error("Tentacle: could not copy %s into the export (%s)." % [from.path_join(file_name), error_string(error)])
	for folder in DirAccess.get_directories_at(from):
		_copy(from.path_join(folder), to.path_join(folder), written)


## Removes [param folder] and everything in it.
static func _remove(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file_name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file_name))
	for child in DirAccess.get_directories_at(folder):
		_remove(folder.path_join(child))
	DirAccess.remove_absolute(folder)
