# Isolated asset lab

This project is not a game release. Run `python3 lab/fetch_assets.py` at repo root, then `godot --headless --path lab --script res://inspect.gd` using Godot 4.4.1. To capture an actual rendered asset inspection image, run `godot --path lab --script res://inspect.gd -- --capture`. Results in `lab/out/`. Original asset authors, license, source and pinned hashes are in `assets.json`. No asset is bundled in the production game. Screenshot is an inspection scene, not game art.
