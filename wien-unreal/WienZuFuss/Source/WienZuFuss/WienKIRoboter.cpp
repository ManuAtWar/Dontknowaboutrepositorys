#include "WienKIRoboter.h"
#include "WienKIComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "UObject/ConstructorHelpers.h"
#include "AIController.h"

AWienKIRoboter::AWienKIRoboter()
{
	GetCapsuleComponent()->InitCapsuleSize(35.f, 85.f);
	KI = CreateDefaultSubobject<UWienKIComponent>(TEXT("KI"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> Wuerfel(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> Kugel(TEXT("/Engine/BasicShapes/Sphere.Sphere"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> Zylinder(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	auto Teil = [&](const TCHAR* N, UStaticMesh* M, FVector Pos, FVector Skala)
	{
		UStaticMeshComponent* C = CreateDefaultSubobject<UStaticMeshComponent>(N);
		C->SetupAttachment(GetRootComponent());
		if (M) C->SetStaticMesh(M);
		C->SetRelativeLocation(Pos); C->SetRelativeScale3D(Skala);
		C->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		return C;
	};
	Koerper = Teil(TEXT("Koerper"), Wuerfel.Object, FVector(0, 0, -10), FVector(.5f, .36f, 1.1f));
	Kopf = Teil(TEXT("Kopf"), Kugel.Object, FVector(0, 0, 65), FVector(.48f));
	Antenne = Teil(TEXT("Antenne"), Zylinder.Object, FVector(0, 0, 100), FVector(.03f, .03f, .3f));
	bUseControllerRotationYaw = false;
	GetCharacterMovement()->bOrientRotationToMovement = true;
	GetCharacterMovement()->RotationRate = FRotator(0, 400, 0);
	GetCharacterMovement()->MaxWalkSpeed = 300.f;
	AIControllerClass = AAIController::StaticClass();
	AutoPossessAI = EAutoPossessAI::PlacedInWorldOrSpawned;
}
