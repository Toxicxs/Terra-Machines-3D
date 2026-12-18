#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

[InitializeOnLoad]
public static class PrototypeProjectSetup
{
    private const string ScenePath = "Assets/Scenes/Comparison.unity";

    static PrototypeProjectSetup()
    {
        EditorApplication.delayCall += ConfigureProject;
    }

    private static void ConfigureProject()
    {
        if (EditorApplication.isPlayingOrWillChangePlaymode) return;

        if (!AssetDatabase.IsValidFolder("Assets/Scenes"))
            AssetDatabase.CreateFolder("Assets", "Scenes");

        if (!System.IO.File.Exists(ScenePath))
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            EditorSceneManager.SaveScene(scene, ScenePath);
            AssetDatabase.Refresh();
        }

        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(ScenePath, true)
        };

        PlayerSettings.companyName = "Terra Machines";
        PlayerSettings.productName = "Terra Machines — Unity Test";
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.terramachines.unitytest");
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
        PlayerSettings.stripEngineCode = true;

        Debug.Log("Terra Machines Unity prototype configured. Open the Comparison scene and press Play.");
    }
}
#endif
