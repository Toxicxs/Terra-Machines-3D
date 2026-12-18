# Terra Machines 3D — Unity comparison prototype

This is an isolated Unity prototype. It does not replace or modify the Godot game.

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

## Generate an Android APK with GitHub Actions
The repository now includes `.github/workflows/build-unity-android.yml`. It builds an APK when manually dispatched or when Unity prototype files change on the `unity-prototype` branch.

**One-time requirement:** GitHub Actions needs a valid Unity license file stored as a repository Actions secret named `UNITY_LICENSE`. The workflow cannot activate Unity without it.

For a Unity Personal license, generate an activation request for the same Unity Editor version on a machine with Unity installed, submit the generated `.alf` request through Unity's official license activation page, download the returned `.ulf` license file, then add its full contents in GitHub:
- Repository → Settings → Secrets and variables → Actions
- New repository secret
- Name: `UNITY_LICENSE`
- Value: full contents of the `.ulf` file

Do not commit the license file to the repository or share it in chat. Once the secret is configured, open Actions → **Unity Android APK** → Run workflow. The generated APK will be available under the successful run's Artifacts section.

The Godot project remains in the repository root and continues independently.
