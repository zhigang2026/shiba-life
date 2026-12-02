# Shiba Life

[简体中文](README.md)

Adopt a Shiba Inu from a shelter and care for it through six life stages. Make choices across four time slots each day, teach skills, play minigames and revisit the moments you capture in the album.

This playable source edition runs on Godot 4.7.2. The game interface is in Chinese. It uses original geometric placeholder backgrounds, a programmatically drawn dog and synthesized audio. Godot is the only runtime dependency.

## Run the game

Import `project.godot` using [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) and press **F5** after import, or run these commands from the repository root. Replace `godot` with the path to your Godot executable if needed.

```sh
godot --headless --path . --import
godot --path .
```

The source edition uses its own Godot user-data directory, `ShibaLifeCommunity`.

## Run the self-test

```sh
godot --headless --path . -- --selftest
```

Run the import step first. The test simulates a full life at both standard and compact pacing and exercises save/load, life stages, events and room unlocks. See `selftest_report.txt` for the results.

The repository's game code and placeholder backgrounds are available under the [MIT License](LICENSE). The separately installed [Godot Engine](https://godotengine.org/license/) has its own license notice.
