#pragma once
#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "WienHUD.generated.h"

/** Einfaches Text-HUD: Uhr, was die KI gerade tut, Gedanken, Orte in der Nähe, Tagebuch (K). */
UCLASS()
class WIENZUFUSS_API AWienHUD : public AHUD
{
	GENERATED_BODY()
public:
	virtual void DrawHUD() override;
private:
	void Box(float X, float Y, float W, float H);
	void Zeilen(const FString& T, float X, float& Y, FLinearColor C, float Skala = 1.f, int32 Max = 90);
};
