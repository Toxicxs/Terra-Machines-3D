# Terra Machines 3D

A mobile-first 3D construction and earthmoving simulator prototype made with Godot 4.

## Current prototype
- Third-person follow camera.
- Basic bulldozer-style vehicle built from 3D primitives.
- Accelerate, reverse and steering controls for touchscreen.
- Keyboard controls for desktop testing.
- Construction yard, workshop, material pile and mission marker area.
- Mobile-friendly Compatibility renderer.

## Build locally
1. Install Godot 4.3 or newer.
2. Open this folder using the Godot Project Manager.
3. Run `scenes/main.tscn` (F6) or press Play (F5).

## Android APK
Install the matching Godot export templates and Android build prerequisites, then configure an Android export preset in Godot. The APK export is a later milestone; this initial commit is the playable source prototype, not a compiled APK.

## Roadmap
1. Vehicle physics and camera polish.
2. Excavator with articulated boom, arm and bucket.
3. Material loading/unloading and truck cargo.
4. Terrain deformation and soil simulation.
5. Open-world regions, contracts, garage and progression.
6. Android performance profiling and APK release.

This is an original project inspired by construction-simulator gameplay. It does not use Dirt Town assets or code.
