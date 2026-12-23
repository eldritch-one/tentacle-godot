class_name TentacleBrowserCore
extends RefCounted

## The Tentacle core in a web export, for Embedded mode: the core built for web pages,
## loaded by the page from the [code]TentacleCore/[/code] folder the export puts beside
## its [code].html[/code] file (see [TentacleExportPlugin]).
##
## It has the methods of the GDExtension's [code]TentacleNativeCore[/code], and its
## connections those of [code]TentacleNativeConnection[/code], so
## [TentacleEmbeddedCore] and [TentacleEmbeddedSocket] run on it unchanged. Everything
## goes through [JavaScriptBridge]: a few lines of JavaScript, installed once per page,
## keep each connection's frames until the socket polls them from [code]_process[/code],
## so nothing calls back into GDScript and no thread is needed.

# Unity's TentacleCore.jslib does the same over the C ABI's function names; the two are
# kept alike, and packages/app/tests/web-engine-glue.test.ts runs both against a stand-in
# core. The core loads as an ES module with a dynamic import, which fetches its
# WebAssembly from beside itself, so the page needs nothing else, whatever its address.
#
# Files inside the export's .pck can't be fetched by URL, which is why the export puts
# the core beside the page rather than in the pack.

## The folder beside the page the export puts the core in.
const FOLDER: String = "TentacleCore/"

## The name the page's JavaScript takes on the page.
const INTERFACE: String = "TentacleGodotCore"

# The page's half: the core's module, each connection's frames, and opening a sign-in
# page. External objects (the module, its connections) are reached by quoted names.
# Underscored, so the reference page leaves its text out.
const _SCRIPT: String = r"""
(function () {
  if (globalThis.TentacleGodotCore) return;
  var state = {
    coreUrl: "", config: "", wanted: false, module: null, started: false,
    loading: false, attempts: 0, problem: "", connections: {}, nextId: 1, waitingUrl: null
  };
  var api = {};
  api.importModule = function (url) { return import(url); };
  function folder() {
    var named = state.coreUrl || "TentacleCore/";
    if (named.charAt(named.length - 1) !== "/") named += "/";
    return new URL(named, document.baseURI).href;
  }
  function describe(error) { return error && error.message ? error.message : String(error); }
  function load() {
    if (state.loading || state.module !== null) return;
    state.loading = true;
    state.attempts += 1;
    var moduleUrl = folder() + "tentacle_wasm.js" + (state.attempts > 1 ? "?attempt=" + state.attempts : "");
    api.importModule(moduleUrl).then(function (module) {
      return module["default"]().then(function () { return module; });
    }).then(function (module) {
      state.loading = false;
      state.module = module;
      state.problem = "";
      if (state.wanted) begin();
    }, function (error) {
      state.loading = false;
      fail("it could not be loaded from " + moduleUrl + " (" + describe(error) + ")");
    });
  }
  function begin() {
    if (state.started) return;
    try {
      state.module["start"](state.config);
    } catch (error) {
      fail("it did not start (" + describe(error) + ")");
      return;
    }
    state.started = true;
    for (var id in state.connections) attach(state.connections[id]);
  }
  function fail(problem) {
    state.problem = problem;
    for (var id in state.connections) {
      var connection = state.connections[id];
      if (connection.live === null && !connection.closed) {
        connection.closed = true;
        connection.reason = "Tentacle's core could not start in this page: " + problem;
      }
    }
  }
  function attach(connection) {
    if (connection.live !== null || connection.closed) return;
    var live = state.module["connect"]();
    if (live === null || live === undefined) {
      connection.closed = true;
      connection.reason = "the embedded core is not running";
      return;
    }
    connection.live = live;
    live["listen"](function (frames) {
      for (var i = 0; i < frames.length; i++) connection.inbox.push(frames[i]);
    }, function (reason) {
      connection.closed = true;
      connection.reason = String(reason);
    });
    var waiting = connection.outbox;
    connection.outbox = [];
    for (var i = 0; i < waiting.length; i++) live["send"](waiting[i]);
  }
  function openWindow(url) {
    var opened = null;
    try { opened = window.open(url, "_blank"); } catch (error) { opened = null; }
    if (opened) { try { opened.opener = null; } catch (error) {} }
    return !!opened;
  }
  api.start = function (config, coreUrl) {
    if (state.wanted) return;
    state.config = String(config);
    state.coreUrl = String(coreUrl || "");
    state.wanted = true;
    state.started = false;
    if (state.module !== null) begin();
    else load();
  };
  api.stop = function () {
    state.wanted = false;
    if (state.started) state.module["stop"]();
    state.started = false;
    for (var id in state.connections) {
      var connection = state.connections[id];
      if (!connection.closed) {
        connection.closed = true;
        connection.reason = "the embedded core stopped";
      }
    }
  };
  api.isRunning = function () { return state.wanted; };
  api.runningConfig = function () { return state.wanted ? state.config : ""; };
  api.version = function () { return state.module !== null ? String(state.module["version"]()) : ""; };
  api.problem = function () { return state.problem; };
  api.openConnection = function () {
    if (!state.wanted) return 0;
    var id = state.nextId++;
    var connection = { inbox: [], outbox: [], live: null, closed: false, reason: "" };
    state.connections[id] = connection;
    if (state.started) attach(connection);
    else if (state.module === null) load();
    else if (state.problem !== "") {
      connection.closed = true;
      connection.reason = "Tentacle's core could not start in this page: " + state.problem;
    }
    return id;
  };
  api.send = function (id, frame) {
    var connection = state.connections[id];
    if (!connection || connection.closed) return false;
    if (connection.live === null) {
      connection.outbox.push(String(frame));
      return true;
    }
    return !!connection.live["send"](String(frame));
  };
  api.poll = function (id, max) {
    var connection = state.connections[id];
    if (!connection || connection.inbox.length === 0) return "[]";
    return JSON.stringify(connection.inbox.splice(0, Math.max(1, max)));
  };
  api.isClosed = function (id) {
    var connection = state.connections[id];
    return !connection || (connection.closed && connection.inbox.length === 0);
  };
  api.closeReason = function (id) {
    var connection = state.connections[id];
    return connection ? connection.reason : "";
  };
  api.close = function (id) {
    var connection = state.connections[id];
    if (!connection) return;
    delete state.connections[id];
    connection.closed = true;
    if (connection.live !== null) connection.live["close"]();
  };
  api.openUrl = function (url) {
    if (openWindow(url)) return;
    var listening = state.waitingUrl !== null;
    state.waitingUrl = String(url);
    if (listening) return;
    var openWaiting = function () {
      document.removeEventListener("pointerup", openWaiting, true);
      document.removeEventListener("keyup", openWaiting, true);
      var waiting = state.waitingUrl;
      state.waitingUrl = null;
      if (waiting !== null) openWindow(waiting);
    };
    document.addEventListener("pointerup", openWaiting, true);
    document.addEventListener("keyup", openWaiting, true);
  };
  globalThis.TentacleGodotCore = api;
})();
"""

## The last problem reported, so a connection that keeps retrying says each one once.
static var _reported: String = ""

## The page's half, or a stand-in a test hands over.
var _page: Object = null


## The core in this page, over [param page] when a test hands one over in place of the
## page's own.
func _init(page: Object = null) -> void:
	_page = page if page != null else _install()


## Whether the page can run the core at all: a web export, whose JavaScript is reachable.
static func is_available() -> bool:
	return OS.has_feature("web") and _install() != null


## Installs the page's half once, and returns it.
static func _install() -> Object:
	if not OS.has_feature("web"):
		return null
	var existing: Object = JavaScriptBridge.get_interface(INTERFACE)
	if existing != null:
		return existing
	JavaScriptBridge.eval(_SCRIPT, true)
	return JavaScriptBridge.get_interface(INTERFACE)


## Whether the core is running, or loading to run.
func is_running() -> bool:
	return _page != null and bool(_page.call("isRunning"))


## The core's version, or empty until it has loaded.
func version() -> String:
	return str(_page.call("version")) if _page != null else ""


## Starts the core with [param config], loading it first. Returns why it can't, or empty:
## a load that fails later closes the connections waiting for it instead.
func start(config: String) -> String:
	if _page == null:
		return "this is not a web export"
	_page.call("start", config, FOLDER)
	return ""


## The settings the running core was started with.
func running_config() -> String:
	return str(_page.call("runningConfig")) if _page != null else ""


## Why the core could not load or start in this page, or empty.
func problem() -> String:
	return str(_page.call("problem")) if _page != null else ""


## Opens a connection to the core, or null when it is not running.
func open_connection() -> Object:
	if _page == null:
		return null
	# Not "connect", which every Godot object has already.
	var id := int(_page.call("openConnection"))
	if id == 0:
		return null
	return TentacleBrowserConnection.new(_page, id)


## Stops the core, closing every connection to it.
func stop() -> void:
	if _page != null:
		_page.call("stop")


## What Embedded mode reports when the core could not load or start in this page, for
## [param problem], the page's own words.
@warning_ignore("shadowed_variable") # Hides problem(), which this never calls.
static func load_problem(problem: String) -> String:
	return (
		"Tentacle's core could not start in this page: %s. A web export carries it in "
		% problem
		+ "%s beside the page only when its Build Mode is Embedded or the Project Setting "
		% FOLDER
		+ "tentacle/embedded/include_core_in_paired_builds is on, and the page loads it from "
		+ "the export's own server"
	)


# Reports problem once, however many connections it closes.
@warning_ignore("shadowed_variable") # Hides problem(), which this never calls.
static func _report(problem: String) -> void:
	if problem.is_empty() or problem == _reported:
		return
	_reported = problem
	TentacleLog.warn("%s. Retrying in the background" % load_problem(problem))


## Opens [param url] in a new tab: at once when the browser allows it, and otherwise on
## the player's next click or key press on the page, since a browser opens a tab only for
## one, and a sign-in page is asked for a moment after it.
func open_url(url: String) -> Error:
	if _page == null:
		return ERR_UNAVAILABLE
	_page.call("openUrl", url)
	return OK


## One connection to the core in this page, with the methods of the GDExtension's
## [code]TentacleNativeConnection[/code].
class TentacleBrowserConnection:
	extends RefCounted

	var _page: Object
	var _id: int

	func _init(page: Object, id: int) -> void:
		_page = page
		_id = id

	## Hands the core one frame. False once the connection is closed.
	func send(frame: String) -> bool:
		return bool(_page.call("send", _id, frame))

	## Up to [param max_frames] frames from the core, in order.
	func poll(max_frames: int) -> PackedStringArray:
		var frames := PackedStringArray()
		var parsed: Variant = JSON.parse_string(str(_page.call("poll", _id, max_frames)))
		if parsed is Array:
			for frame: Variant in parsed:
				frames.append(str(frame))
		return frames

	## Whether the connection is closed, with every frame before the close handed over. A
	## connection closed because the core could not load says why, once.
	func is_closed() -> bool:
		var closed := bool(_page.call("isClosed", _id))
		if closed:
			TentacleBrowserCore._report(str(_page.call("problem")))
		return closed

	## Why the connection closed, or empty.
	func close_reason() -> String:
		return str(_page.call("closeReason", _id))

	## Closes the connection, ending its session.
	func close() -> void:
		_page.call("close", _id)
