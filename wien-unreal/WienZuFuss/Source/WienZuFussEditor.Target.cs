using UnrealBuildTool;
using System.Collections.Generic;

public class WienZuFussEditorTarget : TargetRules
{
	public WienZuFussEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("WienZuFuss");
	}
}
