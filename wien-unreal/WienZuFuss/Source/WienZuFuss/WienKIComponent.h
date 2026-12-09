// Wien zu Fuß – die lernende KI als Unreal-Komponente.
// Hänge diese Komponente an eine Figur (z. B. AWienKIRoboter oder deinen MetaHuman).
// Die KI lebt in Spielzeit, lernt an echten Wiener Orten und merkt sich alles (SaveGame).
#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "WienKIComponent.generated.h"

USTRUCT()
struct FWienOrt
{
	GENERATED_BODY()
	FString Id, Name, Beschreibung;
	float Oeffnet = 0.f, Schliesst = 24.f;
	bool bLaden = false, bMenschen = false;
	FVector2D Pos = FVector2D::ZeroVector; // Meter: X = Osten, Y = Süden, 0/0 = Stephansdom
};

USTRUCT()
struct FWienWissen
{
	GENERATED_BODY()
	FString Id, Name, Bereich, Gedanke;
	TArray<FString> Braucht, Orte;
	int32 Tiefe = 1;
};

USTRUCT(BlueprintType)
struct FWienGedanke
{
	GENERATED_BODY()
	UPROPERTY(BlueprintReadOnly, Category = "Wien KI") float Stunde = 0.f;
	UPROPERTY(BlueprintReadOnly, Category = "Wien KI") FString Text;
	UPROPERTY(BlueprintReadOnly, Category = "Wien KI") FString Art; // "", "lernen", "aha"
};

DECLARE_DYNAMIC_MULTICAST_DELEGATE_TwoParams(FWienGedankeEvent, const FString&, Text, const FString&, Art);

UENUM()
enum class EWienTun : uint8 { Nichts, Unterwegs, Lernen, Vertiefen, Laden, Reden, Schauen, Leer, Mitkommen };

UCLASS(ClassGroup = (Wien), meta = (BlueprintSpawnableComponent))
class WIENZUFUSS_API UWienKIComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UWienKIComponent();

	/** Spielsekunden pro echter Sekunde (10 = wie im Browserspiel). Taste T wechselt 10/60/360. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Wien KI") float Zeitraffer = 10.f;
	/** JSON mit Orten und Wissen, relativ zum Content-Ordner. */
	UPROPERTY(EditAnywhere, Category = "Wien KI") FString DatenDatei = TEXT("WienKI/wien_ki_daten.json");
	/** Gehtempo der KI in Metern pro Spielstunde. */
	UPROPERTY(EditAnywhere, Category = "Wien KI") float GehTempo = 1500.f;
	/** Höhe (cm), ab der nach unten zum Boden getastet wird. */
	UPROPERTY(EditAnywhere, Category = "Wien KI") float TastHoehe = 100000.f;
	/** Sonne nach Tageszeit drehen (erstes DirectionalLight in der Welt). */
	UPROPERTY(EditAnywhere, Category = "Wien KI") bool bSonneSteuern = true;

	UPROPERTY(BlueprintAssignable, Category = "Wien KI") FWienGedankeEvent OnGedanke;

	UFUNCTION(BlueprintCallable, Category = "Wien KI") FString Reden();
	UFUNCTION(BlueprintCallable, Category = "Wien KI") void SetzeMitkommen(bool bAn, AActor* Spieler);
	UFUNCTION(BlueprintCallable, Category = "Wien KI") void NeuStarten();
	UFUNCTION(BlueprintPure, Category = "Wien KI") bool GehtMit() const { return bMitkommen; }
	UFUNCTION(BlueprintPure, Category = "Wien KI") FString StatusText() const;
	UFUNCTION(BlueprintPure, Category = "Wien KI") FString UhrText() const;
	UFUNCTION(BlueprintPure, Category = "Wien KI") FString WissenText() const;
	UFUNCTION(BlueprintPure, Category = "Wien KI") FString LetzterGedanke() const { return Log.Num() ? Log.Last().Text : FString(); }
	UFUNCTION(BlueprintPure, Category = "Wien KI") TArray<FWienGedanke> Tagebuch() const { return Log; }
	UFUNCTION(BlueprintPure, Category = "Wien KI") FString OrtInDerNaehe(FVector Welt, float RadiusMeter, FString& Info) const;

	/** Simulationsposition der KI in Unreal-Weltkoordinaten (Z = Boden). */
	FVector WeltPosition() const;
	bool FaehrtUBahn() const { return bUBahn; }

protected:
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;
	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

private:
	// ---- Daten ----
	TArray<FWienOrt> Orte;
	TMap<FString, int32> OrtIndex;
	TArray<FWienWissen> Wissen;
	TMap<FString, int32> WissenIndex;
	TArray<TTuple<FString, FString, FString>> AhaListe;
	TArray<FString> FragenVorlagen;
	TArray<FString> Bereiche;
	TArray<FVector2D> Stationen;
	bool LadeDaten();

	// ---- Zustand (wird gespeichert) ----
	double Stunde = 8.0;
	FVector2D Pos = FVector2D::ZeroVector;
	float Akku = 100.f;
	TMap<FString, int32> Gelernt;        // Id -> Tag
	TMap<FString, float> Fortschritt;
	TMap<FString, int32> Tiefe;
	TMap<FString, float> TiefeFortschritt;
	TSet<FString> Aha, Bekannt;
	TMap<FString, float> Vorliebe;
	TArray<FWienGedanke> Log;
	TArray<FString> Fragen;
	int32 OffeneFragen = 0;
	bool bFertig = false;

	// ---- Tätigkeit ----
	EWienTun Tun = EWienTun::Nichts;
	FString TunWissen, TunOrt;
	double TunBis = 0.0;
	// Reise: Liste von Wegpunkten; bei U-Bahn-Abschnitten wird gefahren statt gegangen
	struct FAbschnitt { FVector2D Ziel; bool bFahren = false; double Dauer = 0.0; };
	TArray<FAbschnitt> Reise;
	double AbschnittZeit = 0.0;
	EWienTun NachReise = EWienTun::Nichts;
	FString NachReiseWissen, NachReiseOrt;
	bool bUBahn = false;
	bool bMitkommen = false;
	TWeakObjectPtr<AActor> SpielerRef;
	bool bOffline = false;
	float SpeicherTimer = 0.f;

	// ---- Logik ----
	void Schritt(double Dt);
	void Entscheiden();
	void GeheZu(const FString& OrtId, EWienTun Danach, const FString& WissenId);
	void PlaneReise(FVector2D Ziel, EWienTun Danach, const FString& OrtId, const FString& WissenId);
	void Erkunden();
	void Starte(EWienTun T, const FString& OrtId, const FString& WissenId);
	void Lerne(const FWienWissen& K);
	void AddFortschritt(const FWienWissen& K, float V);
	void Entdecken();
	void Denke(const FString& Text, const FString& Art = FString());
	void DenkeTyp(int32 Typ);
	TArray<const FWienWissen*> Verfuegbar() const;
	float LernRate(const FWienWissen& K, bool bVorOrt) const;
	float ReiseZeit(FVector2D Z) const;
	bool Offen(const FString& OrtId, double H) const;
	bool IstNacht() const;
	int32 Sprache() const;
	bool Kann(const FString& Id) const { return Gelernt.Contains(Id); }
	int32 Tag() const { return FMath::FloorToInt(Stunde / 24.0); }
	FString OrtName(const FString& Id) const;
	void NeueFrage();
	int32 NaechsteStation(FVector2D P) const;

	// ---- Welt ----
	void FigurBewegen(float DeltaTime);
	float BodenZ(FVector2D P) const;
	void SonneStellen();
	void Speichern();
	void Laden();
	FString SpeicherSlot() const { return TEXT("WienKI"); }
	float BlasenZeit = 0.f;
	class UTextRenderComponent* Blase = nullptr;
};
