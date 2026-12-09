#pragma once
#include "CoreMinimal.h"
#include "GameFramework/SaveGame.h"
#include "WienKISave.generated.h"

/** Gedächtnis der KI: der ganze Zustand als JSON-Text plus Zeitpunkt (für das Weiterlernen, während das Spiel zu ist). */
UCLASS()
class WIENZUFUSS_API UWienKISave : public USaveGame
{
	GENERATED_BODY()
public:
	UPROPERTY() FString Json;
	UPROPERTY() FDateTime Gespeichert;
	UPROPERTY() float Zeitraffer = 10.f;
};
