# Tentacle for Godot

Connect your Godot game to Twitch, Kick, and YouTube with [Tentacle](https://www.tentacle.live): stream events, chat, custom events, custom controls, viewer properties, and OBS calls, delivered as ordinary Godot signals.

## Requirements

- Godot 4.4 or newer
- The Tentacle desktop app, for Paired mode. Embedded mode doesn't need it.

The addon is pure GDScript, so there is nothing to compile. It imports and exports everywhere Godot does, and on a platform Tentacle does not run on it simply never connects rather than breaking your project. The one native piece is Tentacle's core in `addons/tentacle_embedded`, which only Embedded mode uses.

## Two modes

- **Paired mode**, the default, connects your game to the Tentacle desktop app running on the same computer. The app holds the Twitch, Kick, and YouTube connections. Use it while you develop, and for a game only you stream.
- **Embedded mode** runs Tentacle inside your game, so the streamers who play it don't need the Tentacle app: they sign in to their own accounts from your game's menus. Use it when you release your game for others to stream. It runs on 64-bit Windows and Linux, and in web exports. Custom controls don't work in it, because they live in the Tentacle app.

To release with Embedded mode, set **Build Mode** to **Embedded** in **Project Settings**, under **Tentacle > Connection**. [Embedded Mode](https://www.tentacle.live/docs/godot/setup/embedded/) has the rest, signing players in included.

## Install

1. Unzip the download into your project, so its folders sit at `res://addons/tentacle/` and `res://addons/tentacle_embedded/`.
2. Open **Project > Project Settings > Plugins** and tick **Tentacle**.

Enabling the plugin is what installs the `Tentacle` autoload, which is how your game reaches everything. No restart needed.

## Use

```gdscript
extends Node

func _ready() -> void:
    Tentacle.OnChatMessage.connect(_on_chat_message)
    Tentacle.OnDonation.connect(_on_donation)

func _on_chat_message(chat_message: TclStreamEvent_Anywhere_ChatMessage, viewer: TclViewer) -> void:
    print("%s: %s" % [viewer.display_name, chat_message.text])

func _on_donation(_event: TclStreamEvent_Anywhere_Donation, viewer: TclViewer) -> void:
    $Fireworks.burst(viewer.color)
```

The autoload's own stream signals work across platforms: `OnChatMessage` fires for a chat message on Twitch, Kick, or YouTube. Each platform's own events are on `Tentacle.twitch`, `Tentacle.kick`, and `Tentacle.youtube`, with a signal per event kind named as that platform's documentation names it and carrying that kind's type, such as `Tentacle.twitch.OnChannelCheer`, `Tentacle.kick.OnChannelFollow`, and `Tentacle.youtube.OnSuperChat`, so a handler never casts.

The other surfaces hang off the autoload too: `custom_controls`, `custom_events`, `viewer_properties`, `viewers`, `obs`, `bot`, and `timers`. To connect signals from the editor's Node dock instead of from code, add a `TentacleEventRelay` node to your scene, plus a `TentacleTwitchEventRelay`, `TentacleKickEventRelay`, or `TentacleYouTubeEventRelay` for a platform's own signals.

For a custom control, add a `TclCustomControlComponent_Slider` (or Button, Color, Int, Number, Select, Switch, Text, Vector2, Vector3, Vector4) node to your scene, set its label in the Inspector, and connect `OnValueCommittedFromApp`. Nothing to register, no ids to keep unique.

The connection settings (Auto Connect, Session Label and the rest) are under **Project > Project Settings > General > Tentacle**.

In Paired mode, the Tentacle app does not have to be running when your game starts. The addon keeps looking for it and connects whenever it appears, backing off from one second to thirty between attempts, so a closed Tentacle costs your game nothing, and no call here will throw into your game loop because Tentacle is closed.

Full documentation: <https://www.tentacle.live/docs/godot/setup/>

## Going back to an older version

1. Close Godot.
2. Delete `addons/tentacle` and `addons/tentacle_embedded` from your project.
3. Unzip the older version into your project.
4. Open the project again and let Godot finish importing.

In Paired mode, your data is in the Tentacle app, so this doesn't change it.

In Embedded mode, the older version leaves data that a newer one has updated as it is, and keeps everything in memory instead, so nothing is saved. To save again, do one of these:

- Install the newer version again.
- Move the data folder, `user://Tentacle` unless your project names another, somewhere else. Tentacle starts a fresh one.
- Restore a copy from the data folder's `backups` folder. Tentacle keeps one from each time another version opened the data, up to ten.

## License

See LICENSE beside this file.
