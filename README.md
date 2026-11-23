# Tentacle for Godot

The Tentacle addon for Godot 4.4 and later: `addons/tentacle` and `addons/tentacle_embedded`, as each release ships them on https://www.tentacle.live/download.

Every version is a tag, `v<version>`; this one is `v1.3.0-alpha.2`. `main` is the newest stable version, and `all-releases` holds every version in the order they were published.

## Install this version

With gd-plug, in `plug.gd`:

```gdscript
plug("https://github.com/eldritch-one/tentacle-godot.git", {"tag": "v1.3.0-alpha.2"})
```

then `godot --headless -s plug.gd install`.

With GodotEnv, in `addons.json` (one entry for each folder):

```json
{
  "addons": {
    "tentacle": { "url": "https://github.com/eldritch-one/tentacle-godot.git", "checkout": "v1.3.0-alpha.2", "subfolder": "addons/tentacle" },
    "tentacle_embedded": { "url": "https://github.com/eldritch-one/tentacle-godot.git", "checkout": "v1.3.0-alpha.2", "subfolder": "addons/tentacle_embedded" }
  }
}
```

then `godotenv addons install`.

With git alone:

```sh
git clone --depth 1 --branch v1.3.0-alpha.2 https://github.com/eldritch-one/tentacle-godot.git tentacle-godot
```

and copy its `addons/tentacle` and `addons/tentacle_embedded` into your project's `addons/`.

A git submodule does not work: Godot needs the addon at `res://addons/tentacle`, and a submodule puts this repository's root, not its `addons/` folder, where it is added.

## Switch version, or go back

Close the project in the editor. Put the tag of the version you want in place of this one (`tag` for gd-plug, the `checkout` values for GodotEnv) and install again; going back to an earlier version is the same. Each version's README lists the folders it holds, so take its entries. With git alone, delete the addon's folders and copy them from a clone at the other tag.

GodotEnv checks out the tag before it fetches, so installing a version published after its cache was made fails with `Failed to run git ... checkout <tag>`. Delete the project's `.addons` folder and run `godotenv addons install` again.

## Licenses

The addon's license is in `LICENSE`, and the Tentacle core library it carries is under the Tentacle Core License, in `TENTACLE-CORE-LICENSE.md`.

## Help

Questions or problems: ask in the Tentacle Discord, https://discord.gg/7tNBPaAR4z, or write to support@tentacle.live. This repository holds released versions only, so it takes no issues or pull requests.
