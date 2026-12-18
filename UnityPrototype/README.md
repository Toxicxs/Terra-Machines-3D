# Terra Machines 3D — Unity comparison prototype

This is an isolated Unity prototype in the existing repository. It does not replace or modify the Godot game.

## Target
- Android, landscape orientation
- Unity 6 Editor: `6000.0.23f1`
- Stylized construction-yard visual direction

## Current comparison milestone
The runtime bootstrap builds a test yard, workshop, stockpile, an excavator blockout with separate track rollers, cab glazing, articulated boom, dipper, bucket teeth and visible hydraulic cylinders, plus a stylized construction operator with helmet, face, high-visibility vest and articulated-looking limbs.

**Important:** these are procedural prototype meshes made from Unity primitives, not final production assets. The goal is to compare the rendering pipeline and proportions before investing in final Blender models, textures, rigging and animations.

## Open and preview in Unity
1. Install Unity 6 Editor `6000.0.23f1` through Unity Hub.
2. Open this `UnityPrototype` folder as a separate project.
3. Wait for scripts to compile. The editor setup script creates the comparison scene and configures a landscape Android application identifier.
4. Open `Assets/Scenes/Comparison.unity` and press Play.

## Can GitHub Actions generate the APK?
**Yes.** The repository contains `.github/workflows/build-unity-android.yml`, which uses GameCI to build an Android APK and upload it as a GitHub Actions artifact.

There is one important limitation: the Unity Editor must be activated with a valid license before GameCI can build. For the hosted GitHub runner, the supported GameCI setup uses a Unity license supplied securely as an Actions secret named `UNITY_LICENSE`. The license must not be committed to the repository.

To respect the no-secret setup requested for this test, the workflow now behaves safely:
- It always checks the Unity project structure and validates the package manifest.
- If `UNITY_LICENSE` is available, it runs the Unity Android APK build and uploads the APK.
- If no license secret is configured, it reports that the project validation passed and skips the APK build instead of failing with a misleading build error.

Without a GitHub secret, a lawful alternative is to build locally using Unity Hub on a computer where Unity is already activated, then upload the resulting APK to GitHub. A self-hosted GitHub Actions runner on that licensed computer is another option; a standard hosted runner cannot reuse a license activated on a different machine.

## Godot project
The Godot project remains in the repository root and continues independently.
