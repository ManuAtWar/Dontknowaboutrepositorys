#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "WienSpieler.generated.h"

/** Deine Figur: gehen (WASD), laufen (Shift), umsehen (Maus), E reden, F mitnehmen, K Tagebuch, T Zeitraffer, J zur KI. */
UCLASS()
class WIENZUFUSS_API AWienSpieler : public ACharacter
{
	GENERATED_BODY()
public:
	AWienSpieler();
	UPROPERTY(VisibleAnywhere, Category = "Wien") class USpringArmComponent* Arm;
	UPROPERTY(VisibleAnywhere, Category = "Wien") class UCameraComponent* Kamera;
	UPROPERTY(VisibleAnywhere, Category = "Wien") class UStaticMeshComponent* Koerper;

	FString Meldung; float MeldungZeit = 0.f;
	bool bTagebuch = false;
	class UWienKIComponent* FindeKI() const;

protected:
	virtual void SetupPlayerInputComponent(class UInputComponent* In) override;
	virtual void Tick(float DeltaTime) override;
private:
	void Vor(float V); void Seite(float V); void Drehen(float V); void Nicken(float V); void Zoom(float V);
	void LaufenAn(); void LaufenAus(); void Reden(); void Mitkommen(); void Tagebuch(); void Zeit(); void ZurKI();
	void Sag(const FString& S) { Meldung = S; MeldungZeit = 7.f; }
};
