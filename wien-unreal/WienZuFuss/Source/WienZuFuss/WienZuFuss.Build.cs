using UnrealBuildTool;

public class WienZuFuss : ModuleRules
{
	public WienZuFuss(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		PublicDependencyModuleNames.AddRange(new string[] {
			"Core", "CoreUObject", "Engine", "InputCore", "AIModule", "Json", "JsonUtilities"
		});
	}
}
