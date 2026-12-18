using UnityEngine;

public static class PrototypeBootstrap
{
    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    private static void BuildTestYard()
    {
        if (GameObject.Find("TM_Unity_Prototype") != null) return;

        var root = new GameObject("TM_Unity_Prototype");
        CreateLighting(root.transform);
        CreateGround(root.transform);
        CreateYard(root.transform);
        CreateExcavator(root.transform, new Vector3(0f, 0f, 0f));
        CreateOperator(root.transform, new Vector3(4.0f, 0f, 1.5f));
        CreateCamera(root.transform);
    }

    private static Material Mat(Color color, float metallic = 0f, float smoothness = 0.25f)
    {
        var shader = Shader.Find("Universal Render Pipeline/Lit") ?? Shader.Find("Standard");
        var material = new Material(shader);
        material.color = color;
        if (material.HasProperty("_Metallic")) material.SetFloat("_Metallic", metallic);
        if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", smoothness);
        return material;
    }

    private static GameObject Part(Transform parent, string name, PrimitiveType type, Vector3 position,
        Vector3 scale, Color color, Vector3 rotation = default)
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

    private static void CreateLighting(Transform root)
    {
        var lightGo = new GameObject("Sun");
        lightGo.transform.SetParent(root, false);
        lightGo.transform.rotation = Quaternion.Euler(48f, -32f, 0f);
        var light = lightGo.AddComponent<Light>();
        light.type = LightType.Directional;
        light.intensity = 1.25f;
        light.shadows = LightShadows.Soft;
        RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
        RenderSettings.ambientSkyColor = new Color(0.48f, 0.62f, 0.78f);
        RenderSettings.ambientEquatorColor = new Color(0.45f, 0.43f, 0.37f);
        RenderSettings.ambientGroundColor = new Color(0.20f, 0.17f, 0.13f);
    }

    private static void CreateGround(Transform root)
    {
        Part(root, "Earthwork site", PrimitiveType.Cube, new Vector3(0f, -0.35f, 0f),
            new Vector3(90f, 0.6f, 90f), new Color(0.43f, 0.29f, 0.18f));
        Part(root, "Compacted work lane", PrimitiveType.Cube, new Vector3(0f, -0.02f, 10f),
            new Vector3(14f, 0.08f, 38f), new Color(0.30f, 0.27f, 0.22f));
        Part(root, "Material stockpile", PrimitiveType.Sphere, new Vector3(13f, 0.6f, 7f),
            new Vector3(9f, 1.2f, 5f), new Color(0.52f, 0.37f, 0.22f));
        Part(root, "Workshop", PrimitiveType.Cube, new Vector3(-15f, 2.5f, -16f),
            new Vector3(18f, 5f, 10f), new Color(0.25f, 0.34f, 0.38f));
        Part(root, "Workshop roof", PrimitiveType.Cube, new Vector3(-15f, 5.1f, -16f),
            new Vector3(19f, 0.25f, 11f), new Color(0.92f, 0.57f, 0.12f));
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

    private static void CreateExcavator(Transform root, Vector3 origin)
    {
        var machine = new GameObject("Excavator — blockout");
        machine.transform.SetParent(root, false);
        machine.transform.localPosition = origin;
        var yellow = new Color(0.96f, 0.62f, 0.08f);
        var dark = new Color(0.12f, 0.15f, 0.16f);
        var glass = new Color(0.12f, 0.36f, 0.46f);
        Part(machine.transform, "Lower chassis", PrimitiveType.Cube, new Vector3(0f, 0.95f, 0f),
            new Vector3(2.7f, 0.55f, 3.5f), dark);
        Part(machine.transform, "Left track", PrimitiveType.Cube, new Vector3(-1.15f, 0.48f, 0f),
            new Vector3(0.48f, 0.72f, 3.8f), dark);
        Part(machine.transform, "Right track", PrimitiveType.Cube, new Vector3(1.15f, 0.48f, 0f),
            new Vector3(0.48f, 0.72f, 3.8f), dark);
        Part(machine.transform, "Upper body", PrimitiveType.Cube, new Vector3(0f, 1.65f, -0.1f),
            new Vector3(2.35f, 0.9f, 2.2f), yellow);
        Part(machine.transform, "Engine hood", PrimitiveType.Cube, new Vector3(0f, 2.05f, -0.78f),
            new Vector3(2.0f, 0.55f, 0.9f), yellow);
        Part(machine.transform, "Cab frame", PrimitiveType.Cube, new Vector3(-0.63f, 2.55f, 0.52f),
            new Vector3(1.05f, 1.45f, 1.2f), dark);
        Part(machine.transform, "Cab glass", PrimitiveType.Cube, new Vector3(-0.63f, 2.58f, 0.52f),
            new Vector3(0.92f, 1.25f, 1.08f), glass);
        Part(machine.transform, "Boom base", PrimitiveType.Cube, new Vector3(0.7f, 2.15f, 0.7f),
            new Vector3(0.55f, 0.55f, 0.6f), dark);
        Part(machine.transform, "Boom", PrimitiveType.Cube, new Vector3(1.0f, 2.85f, 1.55f),
            new Vector3(0.48f, 2.0f, 0.55f), yellow, new Vector3(-28f, 0f, -18f));
        Part(machine.transform, "Dipper", PrimitiveType.Cube, new Vector3(1.55f, 2.2f, 2.45f),
            new Vector3(0.34f, 1.55f, 0.4f), yellow, new Vector3(-30f, 0f, -12f));
        Part(machine.transform, "Bucket", PrimitiveType.Cube, new Vector3(1.8f, 1.35f, 3.0f),
            new Vector3(0.8f, 0.55f, 0.75f), dark, new Vector3(22f, 0f, 0f));
    }

    private static void CreateOperator(Transform root, Vector3 position)
    {
        var person = new GameObject("Operator — blockout");
        person.transform.SetParent(root, false);
        person.transform.localPosition = position;
        var uniform = new Color(0.93f, 0.48f, 0.08f);
        var pants = new Color(0.12f, 0.20f, 0.28f);
        Part(person.transform, "Torso", PrimitiveType.Capsule, new Vector3(0f, 1.25f, 0f),
            new Vector3(0.58f, 0.72f, 0.34f), uniform);
        Part(person.transform, "Head", PrimitiveType.Sphere, new Vector3(0f, 2.15f, 0f),
            new Vector3(0.38f, 0.42f, 0.36f), new Color(0.78f, 0.55f, 0.40f));
        Part(person.transform, "Helmet", PrimitiveType.Sphere, new Vector3(0f, 2.38f, 0f),
            new Vector3(0.48f, 0.20f, 0.44f), new Color(0.98f, 0.72f, 0.08f));
        Part(person.transform, "Left leg", PrimitiveType.Capsule, new Vector3(-0.18f, 0.48f, 0f),
            new Vector3(0.22f, 0.55f, 0.24f), pants);
        Part(person.transform, "Right leg", PrimitiveType.Capsule, new Vector3(0.18f, 0.48f, 0f),
            new Vector3(0.22f, 0.55f, 0.24f), pants);
    }

    private static void CreateCamera(Transform root)
    {
        var cameraGo = new GameObject("Comparison Camera");
        cameraGo.transform.SetParent(root, false);
        cameraGo.transform.position = new Vector3(10f, 8f, 13f);
        cameraGo.transform.LookAt(new Vector3(0f, 1.2f, 0f));
        var camera = cameraGo.AddComponent<Camera>();
        camera.fieldOfView = 55f;
        camera.clearFlags = CameraClearFlags.Skybox;
        cameraGo.AddComponent<AudioListener>();
    }
}
