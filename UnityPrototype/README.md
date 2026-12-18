# Terra Machines 3D — Unity comparison prototype

This is an isolated Unity prototype. It does not replace or modify the Godot game.

## Target
- Android, landscape orientation
- Unity 6 (6000.0 LTS line)
- Stylized construction-yard visual direction

## Current comparison milestone
The runtime bootstrap builds a test yard, workshop, stockpile, an excavator blockout with separate track rollers, cab glazing, articulated boom, dipper, bucket teeth and visible hydraulic cylinders, plus a stylized construction operator with helmet, face, high-visibility vest and articulated-looking limbs.

**Important:** these are procedural prototype meshes made from Unity primitives, not final production assets. The goal is to compare the rendering pipeline and proportions before investing in final Blender models, textures, rigging and animations.

## Open in Unity
1. Install a Unity 6 LTS Editor through Unity Hub.
2. Open this `UnityPrototype` folder as a separate project.
3. Wait for scripts to compile. The editor setup script creates the comparison scene and configures a landscape Android application identifier.
4. Open `Assets/Scenes/Comparison.unity` and press Play.

## Android build
In Unity Hub, add Android Build Support, Android SDK & NDK Tools, and OpenJDK to the installed Editor. Then use File → Build Settings → Android → Switch Platform → Build.

The Godot project remains in the repository root and continues independently.
