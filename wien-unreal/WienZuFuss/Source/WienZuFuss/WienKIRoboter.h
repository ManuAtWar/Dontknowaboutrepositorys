#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "WienKIRoboter.generated.h"

/** Einfacher Roboter aus Grundformen mit der lernenden KI. Später durch einen MetaHuman ersetzbar:
 *  einfach UWienKIComponent an deinen MetaHuman-Blueprint hängen. */
UCLASS()
class WIENZUFUSS_API AWienKIRoboter : public ACharacter
{
	GENERATED_BODY()
public:
	AWienKIRoboter();
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Wien KI") class UWienKIComponent* KI;
	UPROPERTY(VisibleAnywhere, Category = "Wien KI") class UStaticMeshComponent* Koerper;
	UPROPERTY(VisibleAnywhere, Category = "Wien KI") class UStaticMeshComponent* Kopf;
	UPROPERTY(VisibleAnywhere, Category = "Wien KI") class UStaticMeshComponent* Antenne;
};
