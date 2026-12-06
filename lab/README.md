# Isolated asset lab

This project is not a game release. Run `python3 lab/fetch_assets.py` at repo root, then `godot --headless --path lab --script res://inspect.gd` using Godot 4.4.1. To capture an actual rendered asset inspection image, run `godot --path lab --script res://inspect.gd -- --capture`. Results in `lab/out/`. Original asset authors, license, source and pinned hashes are in `assets.json`. No asset is bundled in the production game. Screenshot is an inspection scene, not game art.

## Rider experiment

After fetching the assets, run `godot --path lab --script res://rider_demo.gd`. W/S move, A/D turn, Shift accelerates, E mounts/dismounts, right mouse drag adjusts heading/pitch. Automated checks: `godot --headless --path lab --script res://rider_demo.gd -- --test`. These are inspection assets, not Song-era game art; seated pose and mount animation are not implemented.

## Melee and equipment lab

Run `python3 lab/fetch_assets.py`, then `godot --path lab --script res://combat_demo.gd`. F/left click attacks, Q guards, G enables target guard, R resets. This isolated static-target demo uses temporary assets, approximate sector sweep hit rules and debug weapon motion; not production attack animation. Logic tests: `godot --headless --path lab --script res://combat_test.gd`.

## Integrated skirmish

Fetch assets, then `godot --path lab --script res://skirmish_demo.gd`. W/S move, A/D turn, Shift accelerates, E mounts, F/LMB attacks, Q guards, Escape exits. Three enemy agents pursue and strike; battle ends in victory/defeat. Debug assets and approximate attacks, not a production game. Tests: `godot --headless --path lab --script res://skirmish_test.gd`.

## Squad and campaign adapter

Skirmish: 1 follow, 2 hold, 3 charge. For integration tests copy the existing campaign implementation using `cp native/core/campaign.gd lab/campaign_base.gd`, then `godot --headless --path lab --script res://squad_test.gd`. The adapter is experimental; no production UI transition or persistent battle transaction yet.

## Playable campaign loop (lab only)

Run `python3 lab/fetch_assets.py`, `cp native/core/campaign.gd lab/campaign_base.gd`, then `godot --path lab --script res://campaign_loop.gd`. Select towns, travel, recruit and buy food. An encounter enables the battle button; use the normal skirmish controls, or Escape to retreat with actual casualties and the campaign retreat penalty. Battle results return to the campaign screen. Lab save is separate. Automated fixture: `godot --headless --path lab --script res://campaign_loop.gd -- --test`. This is not a production release or historical art.
