#include "WienSpieler.h"
#include "WienKIComponent.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/InputComponent.h"
#include "UObject/ConstructorHelpers.h"
#include "EngineUtils.h"

AWienSpieler::AWienSpieler()
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(34.f, 88.f);
	static ConstructorHelpers::FObjectFinder<UStaticMesh> Kapsel(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	Koerper = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Koerper"));
	Koerper->SetupAttachment(GetRootComponent());
	if (Kapsel.Object) Koerper->SetStaticMesh(Kapsel.Object);
	Koerper->SetRelativeScale3D(FVector(.55f, .4f, 1.7f));
	Koerper->SetCollisionEnabled(ECollisionEnabled::NoCollision);

	Arm = CreateDefaultSubobject<USpringArmComponent>(TEXT("Arm"));
	Arm->SetupAttachment(GetRootComponent());
	Arm->TargetArmLength = 450.f;
	Arm->bUsePawnControlRotation = true;
	Arm->SocketOffset = FVector(0, 0, 80);
	Kamera = CreateDefaultSubobject<UCameraComponent>(TEXT("Kamera"));
	Kamera->SetupAttachment(Arm);

	bUseControllerRotationYaw = false;
	GetCharacterMovement()->bOrientRotationToMovement = true;
	GetCharacterMovement()->MaxWalkSpeed = 240.f;
	GetCharacterMovement()->MaxStepHeight = 60.f;
	GetCharacterMovement()->SetWalkableFloorAngle(55.f);
}

void AWienSpieler::SetupPlayerInputComponent(UInputComponent* In)
{
	Super::SetupPlayerInputComponent(In);
	In->BindAxis("Vor", this, &AWienSpieler::Vor);
	In->BindAxis("Seite", this, &AWienSpieler::Seite);
	In->BindAxis("Drehen", this, &AWienSpieler::Drehen);
	In->BindAxis("Nicken", this, &AWienSpieler::Nicken);
	In->BindAxis("Zoom", this, &AWienSpieler::Zoom);
	In->BindAction("Springen", IE_Pressed, this, &ACharacter::Jump);
	In->BindAction("Laufen", IE_Pressed, this, &AWienSpieler::LaufenAn);
	In->BindAction("Laufen", IE_Released, this, &AWienSpieler::LaufenAus);
	In->BindAction("Reden", IE_Pressed, this, &AWienSpieler::Reden);
	In->BindAction("Mitkommen", IE_Pressed, this, &AWienSpieler::Mitkommen);
	In->BindAction("Tagebuch", IE_Pressed, this, &AWienSpieler::Tagebuch);
	In->BindAction("Zeit", IE_Pressed, this, &AWienSpieler::Zeit);
	In->BindAction("ZurKI", IE_Pressed, this, &AWienSpieler::ZurKI);
}

void AWienSpieler::Vor(float V) { if (Controller && V != 0.f) AddMovementInput(FRotationMatrix(FRotator(0, Controller->GetControlRotation().Yaw, 0)).GetUnitAxis(EAxis::X), V); }
void AWienSpieler::Seite(float V) { if (Controller && V != 0.f) AddMovementInput(FRotationMatrix(FRotator(0, Controller->GetControlRotation().Yaw, 0)).GetUnitAxis(EAxis::Y), V); }
void AWienSpieler::Drehen(float V) { AddControllerYawInput(V); }
void AWienSpieler::Nicken(float V) { AddControllerPitchInput(V); }
void AWienSpieler::Zoom(float V) { Arm->TargetArmLength = FMath::Clamp(Arm->TargetArmLength * (V > 0 ? .88f : V < 0 ? 1.14f : 1.f), 150.f, 50000.f); }
void AWienSpieler::LaufenAn() { GetCharacterMovement()->MaxWalkSpeed = 650.f; }
void AWienSpieler::LaufenAus() { GetCharacterMovement()->MaxWalkSpeed = 240.f; }

UWienKIComponent* AWienSpieler::FindeKI() const
{
	for (TActorIterator<AActor> It(GetWorld()); It; ++It)
		if (UWienKIComponent* K = It->FindComponentByClass<UWienKIComponent>()) return K;
	return nullptr;
}

void AWienSpieler::Reden()
{
	UWienKIComponent* K = FindeKI();
	if (!K) return;
	if (FVector::Dist(K->GetOwner()->GetActorLocation(), GetActorLocation()) > 600.f) { Sag(TEXT("Die KI ist zu weit weg. Drück J, um zu ihr zu springen.")); return; }
	Sag(TEXT("KI: „") + K->Reden() + TEXT("“"));
}

void AWienSpieler::Mitkommen()
{
	UWienKIComponent* K = FindeKI();
	if (!K) return;
	if (!K->GehtMit() && FVector::Dist(K->GetOwner()->GetActorLocation(), GetActorLocation()) > 600.f) { Sag(TEXT("Geh näher zur KI, um sie mitzunehmen.")); return; }
	K->SetzeMitkommen(!K->GehtMit(), this);
	Sag(K->GehtMit() ? TEXT("Die KI geht jetzt mit dir und lernt an jedem Ort mit.") : TEXT("Die KI lernt wieder allein weiter."));
}

void AWienSpieler::Tagebuch() { bTagebuch = !bTagebuch; }

void AWienSpieler::Zeit()
{
	if (UWienKIComponent* K = FindeKI())
	{
		K->Zeitraffer = K->Zeitraffer < 30.f ? 60.f : K->Zeitraffer < 200.f ? 360.f : 10.f;
		Sag(FString::Printf(TEXT("Zeitraffer: %.0fx"), K->Zeitraffer));
	}
}

void AWienSpieler::ZurKI()
{
	UWienKIComponent* K = FindeKI();
	if (!K) return;
	if (K->FaehrtUBahn()) { Sag(TEXT("Die KI sitzt gerade in der U-Bahn.")); return; }
	SetActorLocation(K->WeltPosition() + FVector(250.f, 250.f, 150.f), false, nullptr, ETeleportType::TeleportPhysics);
}

void AWienSpieler::Tick(float DeltaTime)
{
	Super::Tick(DeltaTime);
	MeldungZeit -= DeltaTime;
	// Unter den Boden gefallen? Zurück nach oben.
	if (GetActorLocation().Z < -60000.f) SetActorLocation(FVector(GetActorLocation().X, GetActorLocation().Y, 30000.f));
}
