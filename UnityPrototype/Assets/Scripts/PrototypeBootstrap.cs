using System.Collections.Generic;
using UnityEngine;

public static class PrototypeBootstrap
{
    private static readonly Dictionary<Color, Material> Materials = new Dictionary<Color, Material>();

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    private static void BuildTestYard()
    {
        if (GameObject.Find("TM_Unity_Prototype") != null) return;
        var root = new GameObject("TM_Unity_Prototype");
        CreateLighting(root.transform);
        CreateWorld(root.transform);
        CreateYard(root.transform);
        CreateExcavator(root.transform, new Vector3(-1.5f, 0f, 0f));
        CreateOperator(root.transform, new Vector3(4.0f, 0f, 1.0f));
        CreateCamera(root.transform);
    }

    private static Material Mat(Color color, float metallic = 0f, float smoothness = 0.28f)
    {
        if (Materials.TryGetValue(color, out var cached)) return cached;
        var shader = Shader.Find("Standard");
        var material = new Material(shader) { color = color };
        if (material.HasProperty("_Metallic")) material.SetFloat("_Metallic", metallic);
        if (material.HasProperty("_Glossiness")) material.SetFloat("_Glossiness", smoothness);
        Materials[color] = material;
        return material;
    }

    private static GameObject Part(Transform parent, string name, PrimitiveType type,
        Vector3 position, Vector3 scale, Color color, Vector3 rotation = default)
    {
        var go = GameObject.CreatePrimitive(type);
        go.name = name;
        go.transform.SetParent(parent, false);
        go.transform.localPosition = position;
        go.transform.localRotation = Quaternion.Euler(rotation);
        go.transform.localScale = scale;
        var renderer = go.GetComponent<Renderer>();
        renderer.sharedMaterial = Mat(color);
        return go;
    }

    private static GameObject Beam(Transform parent, string name, Vector3 start, Vector3 end,
        float width, Color color)
    {
        var delta = end - start;
        var go = Part(parent, name, PrimitiveType.Cube, (start + end) * 0.5f,
            new Vector3(width, delta.magnitude, width), color);
        go.transform.localRotation = Quaternion.FromToRotation(Vector3.up, delta.normalized);
        return go;
    }

    private static GameObject Hydraulic(Transform parent, string name, Vector3 start,
        Vector3 end, float radius, Color color)
    {
        var delta = end - start;
        var go = Part(parent, name, PrimitiveType.Cylinder, (start + end) * 0.5f,
            new Vector3(radius, delta.magnitude * 0.5f, radius), color);
        go.transform.localRotation = Quaternion.FromToRotation(Vector3.up, delta.normalized);
        return go;
    }

    private static void CreateLighting(Transform root)
    {
        var lightGo = new GameObject("Warm afternoon sun");
        lightGo.transform.SetParent(root, false);
        lightGo.transform.rotation = Quaternion.Euler(48f, -32f, 0f);
        var light = lightGo.AddComponent<Light>();
        light.type = LightType.Directional;
        light.intensity = 1.25f;
        light.color = new Color(1f, 0.91f, 0.78f);
        light.shadows = LightShadows.Soft;
        RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
        RenderSettings.ambientSkyColor = new Color(0.48f, 0.65f, 0.82f);
        RenderSettings.ambientEquatorColor = new Color(0.54f, 0.49f, 0.39f);
        RenderSettings.ambientGroundColor = new Color(0.22f, 0.18f, 0.13f);
        RenderSettings.fog = true;
        RenderSettings.fogColor = new Color(0.68f, 0.73f, 0.75f);
        RenderSettings.fogMode = FogMode.Exponential;
        RenderSettings.fogDensity = 0.003f;
    }

    private static void CreateWorld(Transform root)
    {
        Part(root, "Earthwork site", PrimitiveType.Cube, new Vector3(0f, -0.35f, 0f),
            new Vector3(90f, 0.6f, 90f), new Color(0.43f, 0.29f, 0.18f));
        Part(root, "Compacted work lane", PrimitiveType.Cube, new Vector3(0f, -0.015f, 10f),
            new Vector3(14f, 0.08f, 38f), new Color(0.30f, 0.27f, 0.22f));
        Part(root, "Material stockpile", PrimitiveType.Sphere, new Vector3(13f, 0.55f, 7f),
            new Vector3(9f, 1.1f, 5f), new Color(0.52f, 0.37f, 0.22f));
        Part(root, "Workshop", PrimitiveType.Cube, new Vector3(-15f, 2.5f, -16f),
            new Vector3(18f, 5f, 10f), new Color(0.25f, 0.34f, 0.38f));
        Part(root, "Workshop roof", PrimitiveType.Cube, new Vector3(-15f, 5.1f, -16f),
            new Vector3(19f, 0.25f, 11f), new Color(0.92f, 0.57f, 0.12f));
        for (int i = 0; i < 7; i++)
            Part(root, "Workshop window " + i, PrimitiveType.Cube,
                new Vector3(-21f + i * 2f, 3.35f, -10.92f),
                new Vector3(1.25f, 1.15f, 0.06f), new Color(0.12f, 0.34f, 0.43f));
    }

    private static void CreateYard(Transform root)
    {
        for (int i = 0; i < 8; i++)
        {
            Part(root, "Safety barrier " + i, PrimitiveType.Cube,
                new Vector3(-12f + i * 3.4f, 0.45f, 18f),
                new Vector3(2.3f, 0.9f, 0.35f), new Color(0.95f, 0.66f, 0.10f));
        }
        for (int i = 0; i < 12; i++)
        {
            float x = -35f + i * 6.3f;
            Part(root, "Fence post " + i, PrimitiveType.Cube,
                new Vector3(x, 1f, -35f), new Vector3(0.18f, 2f, 0.18f),
                new Color(0.22f, 0.25f, 0.26f));
        }
    }

    private static void CreateWheel(Transform parent, string name, Vector3 position, float radius)
    {
        var tire = Part(parent, name + " tire", PrimitiveType.Cylinder, position,
            new Vector3(radius * 2f, 0.18f, radius * 2f), new Color(0.055f, 0.065f, 0.07f));
        tire.transform.localRotation = Quaternion.Euler(0f, 0f, 90f);
        var hub = Part(parent, name + " hub", PrimitiveType.Cylinder,
            position + new Vector3(-0.105f, 0f, 0f),
            new Vector3(radius * 0.92f, 0.19f, radius * 0.92f), new Color(0.55f, 0.58f, 0.59f));
        hub.transform.localRotation = Quaternion.Euler(0f, 0f, 90f);
        Part(parent, name + " hub cap", PrimitiveType.Cylinder,
            position + new Vector3(-0.21f, 0f, 0f),
            new Vector3(radius * 0.38f, 0.05f, radius * 0.38f), new Color(0.18f, 0.21f, 0.22f));
    }

    private static void CreateExcavator(Transform root, Vector3 origin)
    {
        var machine = new GameObject("Excavator — detailed blockout");
        machine.transform.SetParent(root, false);
        machine.transform.localPosition = origin;
        var yellow = new Color(0.96f, 0.62f, 0.08f);
        var yellowDark = new Color(0.72f, 0.39f, 0.035f);
        var dark = new Color(0.12f, 0.15f, 0.16f);
        var steel = new Color(0.38f, 0.43f, 0.45f);
        var glass = new Color(0.08f, 0.25f, 0.34f);

        Part(machine.transform, "Lower chassis", PrimitiveType.Cube, new Vector3(0f, 0.92f, 0f),
            new Vector3(2.2f, 0.48f, 3.0f), dark);
        for (int side = -1; side <= 1; side += 2)
        {
            float x = side * 1.16f;
            Part(machine.transform, side < 0 ? "Left track belt" : "Right track belt",
                PrimitiveType.Capsule, new Vector3(x, 0.48f, 0f),
                new Vector3(0.48f, 0.39f, 1.92f), dark, new Vector3(90f, 0f, 0f));
            for (int i = 0; i < 5; i++)
                CreateWheel(machine.transform, "Track roller " + side + " " + i,
                    new Vector3(x, 0.48f, -1.25f + i * 0.62f), 0.31f);
            Part(machine.transform, "Track top rail " + side, PrimitiveType.Cube,
                new Vector3(x, 0.84f, 0f), new Vector3(0.12f, 0.10f, 2.6f), steel);
        }

        Part(machine.transform, "Rotating upper frame", PrimitiveType.Cylinder,
            new Vector3(0f, 1.28f, 0f), new Vector3(1.7f, 0.22f, 1.7f), steel);
        Part(machine.transform, "Upper body", PrimitiveType.Cube, new Vector3(0f, 1.72f, -0.18f),
            new Vector3(2.05f, 0.82f, 2.45f), yellow);
        Part(machine.transform, "Engine hood", PrimitiveType.Cube, new Vector3(0f, 2.08f, -0.95f),
            new Vector3(1.82f, 0.42f, 0.75f), yellowDark);
        for (int i = 0; i < 6; i++)
            Part(machine.transform, "Engine vent " + i, PrimitiveType.Cube,
                new Vector3(-0.62f + i * 0.25f, 2.10f, -1.34f),
                new Vector3(0.055f, 0.24f, 0.025f), dark);

        // Cab with distinct glass panels, pillars, roof and visible operator seat.
        Part(machine.transform, "Cab rear glass", PrimitiveType.Cube, new Vector3(-0.64f, 2.72f, 0.78f),
            new Vector3(0.94f, 1.10f, 0.045f), glass);
        Part(machine.transform, "Cab side glass", PrimitiveType.Cube, new Vector3(-1.12f, 2.72f, 0.28f),
            new Vector3(0.045f, 1.10f, 0.92f), glass);
        Part(machine.transform, "Cab front glass", PrimitiveType.Cube, new Vector3(-0.64f, 2.72f, -0.18f),
            new Vector3(0.94f, 1.10f, 0.045f), glass);
        Part(machine.transform, "Cab roof", PrimitiveType.Cube, new Vector3(-0.64f, 3.31f, 0.30f),
            new Vector3(1.12f, 0.14f, 1.16f), dark);
        for (int side = -1; side <= 1; side += 2)
            Beam(machine.transform, "Cab frame pillar " + side,
                new Vector3(-0.64f + side * 0.52f, 2.14f, -0.18f),
                new Vector3(-0.64f + side * 0.52f, 3.28f, -0.18f), 0.075f, dark);
        Part(machine.transform, "Operator seat", PrimitiveType.Cube, new Vector3(-0.64f, 2.05f, 0.55f),
            new Vector3(0.55f, 0.18f, 0.55f), new Color(0.12f, 0.14f, 0.15f));
        Part(machine.transform, "Seat back", PrimitiveType.Cube, new Vector3(-0.64f, 2.38f, 0.80f),
            new Vector3(0.55f, 0.62f, 0.16f), new Color(0.12f, 0.14f, 0.15f));
        Part(machine.transform, "Dashboard", PrimitiveType.Cube, new Vector3(-0.64f, 2.35f, -0.10f),
            new Vector3(0.72f, 0.16f, 0.18f), dark);

        // Pivoted boom, dipper and bucket, with visible hydraulic cylinders.
        var boomPivot = new GameObject("Boom pivot");
        boomPivot.transform.SetParent(machine.transform, false);
        boomPivot.transform.localPosition = new Vector3(0.72f, 2.25f, 0.65f);
        var boomEnd = new Vector3(0.28f, 1.05f, 1.55f);
        Beam(boomPivot.transform, "Main boom", Vector3.zero, boomEnd, 0.48f, yellow);
        Beam(boomPivot.transform, "Boom reinforcement", new Vector3(-0.02f, -0.08f, 0.18f),
            new Vector3(0.23f, 0.76f, 1.23f), 0.18f, yellowDark);
        Hydraulic(boomPivot.transform, "Boom hydraulic barrel", new Vector3(-0.28f, -0.10f, 0.18f),
            new Vector3(-0.12f, 0.68f, 0.95f), 0.13f, steel);
        Hydraulic(boomPivot.transform, "Boom hydraulic rod", new Vector3(-0.12f, 0.68f, 0.95f),
            new Vector3(0.25f, 1.0f, 1.42f), 0.055f, new Color(0.72f, 0.76f, 0.77f));

        var dipperPivot = new GameObject("Dipper pivot");
        dipperPivot.transform.SetParent(boomPivot.transform, false);
        dipperPivot.transform.localPosition = boomEnd;
        var dipperEnd = new Vector3(0.12f, -0.78f, 1.20f);
        Beam(dipperPivot.transform, "Dipper arm", Vector3.zero, dipperEnd, 0.31f, yellow);
        Hydraulic(dipperPivot.transform, "Bucket cylinder", new Vector3(-0.20f, 0.08f, 0.20f),
            new Vector3(-0.12f, -0.48f, 0.82f), 0.085f, steel);
        Hydraulic(dipperPivot.transform, "Bucket cylinder rod", new Vector3(-0.12f, -0.48f, 0.82f),
            new Vector3(0.08f, -0.68f, 1.06f), 0.04f, new Color(0.78f, 0.80f, 0.81f));
        var bucket = new GameObject("Digging bucket");
        bucket.transform.SetParent(dipperPivot.transform, false);
        bucket.transform.localPosition = dipperEnd;
        Part(bucket.transform, "Bucket back", PrimitiveType.Cube, new Vector3(0f, -0.12f, 0.12f),
            new Vector3(0.78f, 0.50f, 0.22f), dark, new Vector3(18f, 0f, 0f));
        for (int side = -1; side <= 1; side += 2)
            Part(bucket.transform, "Bucket side plate " + side, PrimitiveType.Cube,
                new Vector3(side * 0.36f, -0.08f, 0.37f),
                new Vector3(0.10f, 0.48f, 0.60f), steel, new Vector3(18f, 0f, 0f));
        for (int i = 0; i < 5; i++)
            Part(bucket.transform, "Bucket tooth " + i, PrimitiveType.Cube,
                new Vector3(-0.31f + i * 0.155f, -0.37f, 0.54f),
                new Vector3(0.11f, 0.13f, 0.28f), new Color(0.76f, 0.68f, 0.45f), new Vector3(22f, 0f, 0f));

        // Access steps, work lights, mirrors, exhaust and rear counterweight.
        Part(machine.transform, "Rear counterweight", PrimitiveType.Cube, new Vector3(0f, 1.56f, 1.18f),
            new Vector3(1.85f, 0.68f, 0.48f), yellowDark);
        for (int side = -1; side <= 1; side += 2)
        {
            Part(machine.transform, "Work lamp " + side, PrimitiveType.Sphere,
                new Vector3(side * 0.83f, 3.18f, -0.18f), new Vector3(0.18f, 0.13f, 0.12f),
                new Color(1f, 0.88f, 0.48f));
            Part(machine.transform, "Access step " + side, PrimitiveType.Cube,
                new Vector3(side * 1.05f, 0.95f, -0.45f), new Vector3(0.42f, 0.10f, 0.55f), steel);
            Part(machine.transform, "Mirror " + side, PrimitiveType.Cube,
                new Vector3(side * 1.2f, 2.65f, -0.35f), new Vector3(0.12f, 0.22f, 0.08f), dark);
        }
        Part(machine.transform, "Exhaust stack", PrimitiveType.Cylinder,
            new Vector3(0.72f, 2.55f, -1.0f), new Vector3(0.12f, 0.52f, 0.12f), dark);
    }

    private static void CreateLimb(Transform parent, string name, Vector3 shoulderOrHip,
        Vector3 elbowOrKnee, Vector3 handOrFoot, float width, Color cloth, Color skinOrBoot)
    {
        Beam(parent, name + " upper", shoulderOrHip, elbowOrKnee, width, cloth);
        Beam(parent, name + " lower", elbowOrKnee, handOrFoot, width * 0.78f, cloth);
        Part(parent, name + " joint", PrimitiveType.Sphere, elbowOrKnee,
            Vector3.one * width * 1.08f, cloth);
        Part(parent, name + " end", PrimitiveType.Sphere, handOrFoot,
            Vector3.one * width * 1.05f, skinOrBoot);
    }

    private static void CreateOperator(Transform root, Vector3 position)
    {
        var person = new GameObject("Operator — stylized blockout");
        person.transform.SetParent(root, false);
        person.transform.localPosition = position;
        var uniform = new Color(0.93f, 0.42f, 0.055f);
        var pants = new Color(0.10f, 0.17f, 0.24f);
        var skin = new Color(0.70f, 0.47f, 0.34f);
        var boot = new Color(0.055f, 0.065f, 0.07f);
        var reflective = new Color(1f, 0.82f, 0.18f);

        Part(person.transform, "Torso", PrimitiveType.Capsule, new Vector3(0f, 1.27f, 0f),
            new Vector3(0.58f, 0.48f, 0.34f), uniform);
        Part(person.transform, "High visibility vest front", PrimitiveType.Cube,
            new Vector3(0f, 1.31f, -0.17f), new Vector3(0.52f, 0.48f, 0.035f), new Color(1f, 0.55f, 0.08f));
        Part(person.transform, "Reflective chest band", PrimitiveType.Cube,
            new Vector3(0f, 1.18f, -0.195f), new Vector3(0.54f, 0.055f, 0.025f), reflective);
        for (int side = -1; side <= 1; side += 2)
            Part(person.transform, "Reflective vest stripe " + side, PrimitiveType.Cube,
                new Vector3(side * 0.17f, 1.32f, -0.20f), new Vector3(0.045f, 0.40f, 0.025f), reflective);

        Part(person.transform, "Neck", PrimitiveType.Cylinder, new Vector3(0f, 1.78f, 0f),
            new Vector3(0.15f, 0.12f, 0.15f), skin);
        Part(person.transform, "Head", PrimitiveType.Sphere, new Vector3(0f, 1.99f, 0f),
            new Vector3(0.38f, 0.46f, 0.34f), skin);
        Part(person.transform, "Left ear", PrimitiveType.Sphere, new Vector3(-0.20f, 1.99f, 0f),
            new Vector3(0.09f, 0.13f, 0.10f), skin);
        Part(person.transform, "Right ear", PrimitiveType.Sphere, new Vector3(0.20f, 1.99f, 0f),
            new Vector3(0.09f, 0.13f, 0.10f), skin);
        for (int side = -1; side <= 1; side += 2)
        {
            Part(person.transform, "Eye white " + side, PrimitiveType.Sphere,
                new Vector3(side * 0.075f, 2.04f, -0.153f), new Vector3(0.065f, 0.075f, 0.035f),
                new Color(0.96f, 0.94f, 0.86f));
            Part(person.transform, "Pupil " + side, PrimitiveType.Sphere,
                new Vector3(side * 0.075f, 2.04f, -0.184f), new Vector3(0.027f, 0.04f, 0.018f),
                new Color(0.07f, 0.045f, 0.03f));
        }
        Part(person.transform, "Nose", PrimitiveType.Sphere, new Vector3(0f, 1.98f, -0.17f),
            new Vector3(0.07f, 0.10f, 0.07f), skin);
        Part(person.transform, "Mouth", PrimitiveType.Cube, new Vector3(0f, 1.88f, -0.17f),
            new Vector3(0.10f, 0.018f, 0.018f), new Color(0.20f, 0.08f, 0.055f));

        Part(person.transform, "Hard hat shell", PrimitiveType.Sphere, new Vector3(0f, 2.22f, 0f),
            new Vector3(0.47f, 0.20f, 0.42f), new Color(1f, 0.72f, 0.06f));
        Part(person.transform, "Hard hat brim", PrimitiveType.Cylinder, new Vector3(0f, 2.17f, -0.01f),
            new Vector3(0.52f, 0.035f, 0.48f), new Color(1f, 0.72f, 0.06f));
        Part(person.transform, "Hard hat ridge", PrimitiveType.Cube, new Vector3(0f, 2.31f, 0f),
            new Vector3(0.07f, 0.06f, 0.32f), new Color(1f, 0.80f, 0.16f));

        CreateLimb(person.transform, "Left arm", new Vector3(-0.30f, 1.52f, 0f),
            new Vector3(-0.48f, 1.13f, -0.05f), new Vector3(-0.50f, 0.88f, -0.10f),
            0.16f, uniform, skin);
        CreateLimb(person.transform, "Right arm", new Vector3(0.30f, 1.52f, 0f),
            new Vector3(0.48f, 1.13f, -0.05f), new Vector3(0.50f, 0.88f, -0.10f),
            0.16f, uniform, skin);
        CreateLimb(person.transform, "Left leg", new Vector3(-0.16f, 0.99f, 0f),
            new Vector3(-0.18f, 0.48f, 0.02f), new Vector3(-0.18f, 0.13f, -0.06f),
            0.19f, pants, boot);
        CreateLimb(person.transform, "Right leg", new Vector3(0.16f, 0.99f, 0f),
            new Vector3(0.18f, 0.48f, 0.02f), new Vector3(0.18f, 0.13f, -0.06f),
            0.19f, pants, boot);
        Part(person.transform, "Left boot", PrimitiveType.Cube, new Vector3(-0.18f, 0.08f, -0.13f),
            new Vector3(0.25f, 0.15f, 0.38f), boot);
        Part(person.transform, "Right boot", PrimitiveType.Cube, new Vector3(0.18f, 0.08f, -0.13f),
            new Vector3(0.25f, 0.15f, 0.38f), boot);
    }

    private static void CreateCamera(Transform root)
    {
        var cameraGo = new GameObject("Comparison Camera");
        cameraGo.transform.SetParent(root, false);
        cameraGo.transform.position = new Vector3(12f, 8.5f, 15f);
        cameraGo.transform.LookAt(new Vector3(0f, 1.35f, 0.6f));
        var camera = cameraGo.AddComponent<Camera>();
        camera.fieldOfView = 52f;
        camera.clearFlags = CameraClearFlags.Skybox;
        cameraGo.AddComponent<AudioListener>();
    }
}
