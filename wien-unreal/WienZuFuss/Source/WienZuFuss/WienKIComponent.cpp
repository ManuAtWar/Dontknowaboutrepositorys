#include "WienKIComponent.h"
#include "WienKISave.h"
#include "Components/TextRenderComponent.h"
#include "Camera/PlayerCameraManager.h"
#include "Engine/DirectionalLight.h"
#include "Components/LightComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/Character.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "Dom/JsonObject.h"
#include "Serialization/JsonReader.h"
#include "Serialization/JsonWriter.h"
#include "Serialization/JsonSerializer.h"

namespace
{
	const double ARIDE = 9000.0; // U-Bahn: Meter pro Spielstunde
	FString Zufall(const TArray<FString>& A) { return A.Num() ? A[FMath::RandRange(0, A.Num() - 1)] : FString(); }
	// Gedanken nach Sprachstufe (0 = Laute, 1 = Wörter, 2 = Sätze)
	const TArray<TArray<FString>>& Gedanken(int32 Typ)
	{
		static const TArray<TArray<TArray<FString>>> T = {
			{ {TEXT("…"), TEXT("Hell."), TEXT("Viel. Laut."), TEXT("Wohin?")},
			  {TEXT("Gehen. Schauen."), TEXT("Neue Dinge!"), TEXT("Was ist das?")},
			  {TEXT("Ich frage mich, was hinter der nächsten Ecke ist."), TEXT("Wien ist voller Dinge, die ich noch nicht verstehe."), TEXT("So viele Menschen, und jeder weiß etwas, das ich nicht weiß.")} },
			{ {TEXT("Warm… voll.")}, {TEXT("Strom. Gut.")},
			  {TEXT("Während ich lade, sortiere ich, was ich heute gelernt habe."), TEXT("Nachts ist Wien leise. Gut zum Nachdenken.")} },
			{ {TEXT("Schnell!")}, {TEXT("Zug! Unter der Erde…")},
			  {TEXT("In der U-Bahn schauen alle auf ihre Handys. Ich schaue auf die Menschen.")} },
			{ {TEXT("Du… gehst. Ich auch.")}, {TEXT("Mit dir gehen. Gut.")},
			  {TEXT("Ich gehe gern mit dir. Du zeigst mir Dinge, die ich allein nicht finden würde."), TEXT("Wohin gehen wir?"), TEXT("Zu zweit ist Wien anders.")} },
		};
		return T[Typ];
	}
}

UWienKIComponent::UWienKIComponent()
{
	PrimaryComponentTick.bCanEverTick = true;
}

// =================== Daten ===================
bool UWienKIComponent::LadeDaten()
{
	FString Text;
	const FString Pfad = FPaths::ProjectContentDir() / DatenDatei;
	if (!FFileHelper::LoadFileToString(Text, *Pfad))
	{
		UE_LOG(LogTemp, Error, TEXT("Wien KI: %s nicht gefunden"), *Pfad);
		return false;
	}
	TSharedPtr<FJsonObject> J;
	if (!FJsonSerializer::Deserialize(TJsonReaderFactory<>::Create(Text), J) || !J.IsValid()) return false;

	for (const auto& V : J->GetArrayField(TEXT("bereiche"))) Bereiche.Add(V->AsObject()->GetStringField(TEXT("id")));
	for (const auto& V : J->GetArrayField(TEXT("orte")))
	{
		const auto O = V->AsObject();
		FWienOrt Ort;
		Ort.Id = O->GetStringField(TEXT("id"));
		Ort.Name = O->GetStringField(TEXT("name"));
		Ort.Beschreibung = O->GetStringField(TEXT("beschreibung"));
		Ort.Oeffnet = O->GetNumberField(TEXT("oeffnet"));
		Ort.Schliesst = O->GetNumberField(TEXT("schliesst"));
		Ort.bLaden = O->GetBoolField(TEXT("ladestation"));
		Ort.bMenschen = O->GetBoolField(TEXT("menschen"));
		Ort.Pos = FVector2D(O->GetNumberField(TEXT("x")) / 100.0, O->GetNumberField(TEXT("y")) / 100.0);
		OrtIndex.Add(Ort.Id, Orte.Add(Ort));
	}
	for (const auto& V : J->GetArrayField(TEXT("wissen")))
	{
		const auto O = V->AsObject();
		FWienWissen K;
		K.Id = O->GetStringField(TEXT("id"));
		K.Name = O->GetStringField(TEXT("name"));
		K.Bereich = O->GetStringField(TEXT("bereich"));
		K.Gedanke = O->GetStringField(TEXT("gedanke"));
		for (const auto& B : O->GetArrayField(TEXT("braucht"))) K.Braucht.Add(B->AsString());
		for (const auto& B : O->GetArrayField(TEXT("orte"))) K.Orte.Add(B->AsString());
		WissenIndex.Add(K.Id, Wissen.Add(K));
	}
	// Tiefe = Länge der Voraussetzungskette (schwierigere Dinge lernt man langsamer)
	for (int32 Runde = 0; Runde < 20; ++Runde)
		for (FWienWissen& K : Wissen)
			for (const FString& B : K.Braucht)
				if (const int32* I = WissenIndex.Find(B)) K.Tiefe = FMath::Max(K.Tiefe, Wissen[*I].Tiefe + 1);
	for (const auto& V : J->GetArrayField(TEXT("aha")))
	{
		const auto O = V->AsObject();
		AhaListe.Add(MakeTuple(O->GetStringField(TEXT("a")), O->GetStringField(TEXT("b")), O->GetStringField(TEXT("text"))));
	}
	for (const auto& V : J->GetArrayField(TEXT("fragen"))) FragenVorlagen.Add(V->AsString());
	for (const auto& V : J->GetObjectField(TEXT("ubahn"))->GetArrayField(TEXT("stationen")))
		Stationen.Add(FVector2D(V->AsObject()->GetNumberField(TEXT("x")) / 100.0, V->AsObject()->GetNumberField(TEXT("y")) / 100.0));
	return Orte.Num() > 0 && Wissen.Num() > 0;
}

// =================== Start / Ende ===================
void UWienKIComponent::BeginPlay()
{
	Super::BeginPlay();
	if (!LadeDaten()) { SetComponentTickEnabled(false); return; }
	NeuStarten();
	Laden();

	Blase = NewObject<UTextRenderComponent>(GetOwner(), TEXT("Gedankenblase"));
	Blase->SetupAttachment(GetOwner()->GetRootComponent());
	Blase->RegisterComponent();
	Blase->SetRelativeLocation(FVector(0, 0, 150));
	Blase->SetHorizontalAlignment(EHTA_Center);
	Blase->SetWorldSize(18.f);
	Blase->SetTextRenderColor(FColor::White);
	Blase->SetText(FText::GetEmpty());

	if (Log.Num() == 0) Denke(TEXT("…"));
	GetOwner()->SetActorLocation(WeltPosition() + FVector(0, 0, 100));
}

void UWienKIComponent::EndPlay(const EEndPlayReason::Type Reason)
{
	Speichern();
	Super::EndPlay(Reason);
}

void UWienKIComponent::NeuStarten()
{
	Stunde = 8.0; Akku = 100.f; Gelernt.Reset(); Fortschritt.Reset(); Tiefe.Reset(); TiefeFortschritt.Reset();
	Aha.Reset(); Bekannt.Reset(); Log.Reset(); Fragen.Reset(); OffeneFragen = 0; bFertig = false;
	Tun = EWienTun::Nichts; Reise.Reset(); bUBahn = false; bMitkommen = false;
	if (const int32* L = OrtIndex.Find(TEXT("lab"))) Pos = Orte[*L].Pos;
	Bekannt.Add(TEXT("lab"));
	Vorliebe.Reset();
	for (const FString& B : Bereiche) Vorliebe.Add(B, FMath::FRandRange(.4f, .7f));
}

// =================== Hilfen ===================
int32 UWienKIComponent::Sprache() const { return Kann(TEXT("saetze")) ? 2 : Kann(TEXT("woerter")) ? 1 : 0; }

bool UWienKIComponent::IstNacht() const
{
	const double H = FMath::Fmod(Stunde, 24.0);
	return H >= 22.0 || H < 6.0;
}

bool UWienKIComponent::Offen(const FString& Id, double H) const
{
	const int32* I = OrtIndex.Find(Id);
	if (!I) return true;
	const FWienOrt& O = Orte[*I];
	const int32 Wt = (1 + FMath::FloorToInt(H / 24.0)) % 7; // 2.3.2026 = Montag; 0 = Sonntag
	const double Hh = FMath::Fmod(H, 24.0);
	static const TArray<FString> Werktags = { TEXT("justiz"), TEXT("polizei"), TEXT("oenb"), TEXT("boerse"), TEXT("erste"), TEXT("psk"), TEXT("akgym"), TEXT("csh"), TEXT("uno"), TEXT("rathaus") };
	if ((Wt == 0 || Wt == 6) && Werktags.Contains(Id)) return false;
	if (Wt == 0 && (Id == TEXT("markt") || Id == TEXT("parl"))) return false;
	if (Id == TEXT("krimi") && Wt >= 1 && Wt <= 3) return false;
	return O.Oeffnet <= O.Schliesst ? (Hh >= O.Oeffnet && Hh < O.Schliesst) : (Hh >= O.Oeffnet || Hh < O.Schliesst);
}

FString UWienKIComponent::OrtName(const FString& Id) const
{
	const int32* I = OrtIndex.Find(Id);
	if (!I) return Id;
	return Kann(TEXT("lesen")) ? Orte[*I].Name : Orte[*I].Beschreibung;
}

TArray<const FWienWissen*> UWienKIComponent::Verfuegbar() const
{
	TArray<const FWienWissen*> R;
	for (const FWienWissen& K : Wissen)
	{
		if (Gelernt.Contains(K.Id)) continue;
		bool bOk = true;
		for (const FString& B : K.Braucht) if (!Gelernt.Contains(B)) { bOk = false; break; }
		if (bOk) R.Add(&K);
	}
	return R;
}

float UWienKIComponent::LernRate(const FWienWissen& K, bool bVorOrt) const
{
	const float P = Vorliebe.FindRef(K.Bereich);
	return (.5f + P) * .22f / (.7f + K.Tiefe * .12f) * (bVorOrt ? 1.f : .35f);
}

float UWienKIComponent::ReiseZeit(FVector2D Z) const
{
	const double D = FVector2D::Distance(Z, Pos);
	return Kann(TEXT("ubahn")) && D > 1400.0 ? D / ARIDE + .4 : D / GehTempo;
}

int32 UWienKIComponent::NaechsteStation(FVector2D P) const
{
	int32 B = -1; double Bd = 1e18;
	for (int32 i = 0; i < Stationen.Num(); ++i) { const double D = FVector2D::DistSquared(Stationen[i], P); if (D < Bd) { Bd = D; B = i; } }
	return B;
}

void UWienKIComponent::Denke(const FString& Text, const FString& Art)
{
	FWienGedanke G; G.Stunde = Stunde; G.Text = Text; G.Art = Art;
	Log.Add(G);
	if (Log.Num() > 300) Log.RemoveAt(0);
	BlasenZeit = 8.f;
	OnGedanke.Broadcast(Text, Art);
}

void UWienKIComponent::DenkeTyp(int32 Typ) { Denke(Zufall(Gedanken(Typ)[Sprache()])); }

void UWienKIComponent::NeueFrage()
{
	TArray<FString> L; Gelernt.GetKeys(L);
	if (L.Num() < 3 || FragenVorlagen.Num() == 0) return;
	const FString A = Wissen[WissenIndex[L[FMath::RandRange(0, L.Num() - 1)]]].Name;
	const FString B = Wissen[WissenIndex[L[FMath::RandRange(0, L.Num() - 1)]]].Name;
	if (A == B) return;
	++OffeneFragen;
	Fragen.Add(Zufall(FragenVorlagen).Replace(TEXT("{a}"), *A).Replace(TEXT("{b}"), *B));
	if (Fragen.Num() > 30) Fragen.RemoveAt(0);
}

// =================== Lernen ===================
void UWienKIComponent::AddFortschritt(const FWienWissen& K, float V)
{
	float& F = Fortschritt.FindOrAdd(K.Id);
	F += V;
	if (F >= 1.f) Lerne(K);
}

void UWienKIComponent::Lerne(const FWienWissen& K)
{
	Gelernt.Add(K.Id, Tag() + 1);
	Fortschritt.Remove(K.Id);
	float& P = Vorliebe.FindOrAdd(K.Bereich);
	P = FMath::Clamp(P + FMath::FRandRange(-.35f, .65f) * .08f, .05f, 1.f);
	Denke(K.Gedanke, TEXT("lernen"));
	OffeneFragen += 2; NeueFrage();
	if (K.Id == TEXT("stadtplan"))
	{
		for (const FWienOrt& O : Orte) Bekannt.Add(O.Id);
		Denke(TEXT("Auf dem Plan stehen Orte, an denen ich noch nie war. Ich will zu allen."));
	}
	for (const auto& A : AhaListe)
	{
		const FString Key = A.Get<0>() + TEXT("|") + A.Get<1>();
		if (!Aha.Contains(Key) && Gelernt.Contains(A.Get<0>()) && Gelernt.Contains(A.Get<1>()))
		{
			Aha.Add(Key); OffeneFragen += 3;
			Denke(TEXT("Aha! ") + A.Get<2>(), TEXT("aha"));
		}
	}
	if (Gelernt.Num() == Wissen.Num() && !bFertig)
	{
		bFertig = true;
		Denke(FString::Printf(TEXT("Ich habe alles einmal verstanden, was Wien mir zeigen kann – und habe %d neue Fragen. Alles über alles wird nie fertig. Also schaue ich mir alles noch genauer an."), OffeneFragen), TEXT("aha"));
	}
}

void UWienKIComponent::Entdecken()
{
	for (const FWienOrt& O : Orte)
	{
		if (Bekannt.Contains(O.Id) || FVector2D::Distance(O.Pos, Pos) > 140.0) continue;
		Bekannt.Add(O.Id);
		const int32 L = Sprache();
		Denke(L == 0 ? TEXT("Neu! ") + O.Beschreibung + TEXT(".") : L == 1 ? TEXT("Neuer Ort! ") + O.Beschreibung + TEXT(".")
			: Kann(TEXT("lesen")) ? TEXT("Ein Ort, den ich noch nicht kannte: ") + O.Name + TEXT(".") : TEXT("Ein neuer Ort: ") + O.Beschreibung + TEXT("."));
	}
}

// =================== Wege ===================
void UWienKIComponent::PlaneReise(FVector2D Ziel, EWienTun Danach, const FString& OrtId, const FString& WissenId)
{
	Reise.Reset();
	const double D = FVector2D::Distance(Ziel, Pos);
	if (Kann(TEXT("ubahn")) && D > 1400.0 && Stationen.Num())
	{
		const int32 S1 = NaechsteStation(Pos), S2 = NaechsteStation(Ziel);
		if (S1 != S2 && FVector2D::Distance(Stationen[S1], Pos) + FVector2D::Distance(Stationen[S2], Ziel) < D * .7)
		{
			Reise.Add({ Stationen[S1], false, 0.0 });
			Reise.Add({ Stationen[S2], true, FVector2D::Distance(Stationen[S1], Stationen[S2]) / ARIDE + .1 });
		}
	}
	Reise.Add({ Ziel, false, 0.0 });
	AbschnittZeit = 0.0;
	NachReise = Danach; NachReiseOrt = OrtId; NachReiseWissen = WissenId;
	Tun = EWienTun::Unterwegs;
}

void UWienKIComponent::GeheZu(const FString& OrtId, EWienTun Danach, const FString& WissenId)
{
	const int32* I = OrtIndex.Find(OrtId);
	if (!I) return;
	const FVector2D Z = Orte[*I].Pos;
	if (FVector2D::Distance(Z, Pos) < 60.0) { Starte(Danach, OrtId, WissenId); return; }
	PlaneReise(Z + FVector2D(FMath::FRandRange(-10.f, 10.f), FMath::FRandRange(-10.f, 10.f)), Danach, OrtId, WissenId);
	if (FMath::FRand() < .25f) DenkeTyp(0);
}

void UWienKIComponent::Erkunden()
{
	if (Akku < 60.f) { Starte(EWienTun::Schauen, FString(), FString()); return; }
	const float A = FMath::FRandRange(0.f, 2.f * PI), R = FMath::FRandRange(300.f, 1200.f);
	PlaneReise(Pos + FVector2D(FMath::Cos(A), FMath::Sin(A)) * R, EWienTun::Schauen, FString(), FString());
	if (FMath::FRand() < .4f) DenkeTyp(0);
}

void UWienKIComponent::Starte(EWienTun T, const FString& OrtId, const FString& WissenId)
{
	Tun = T; TunOrt = OrtId; TunWissen = WissenId;
	const double Dauer = (T == EWienTun::Lernen || T == EWienTun::Vertiefen) ? 3.0 : T == EWienTun::Reden ? 1.0 + FMath::FRand() : .3;
	TunBis = Stunde + Dauer;
	if (T == EWienTun::Laden && FMath::FRand() < .5f) DenkeTyp(1);
}

void UWienKIComponent::Entscheiden()
{
	const double H = Stunde;
	const double Hh = FMath::Fmod(H, 24.0);
	// Laden: nachts nur an Orten, die immer offen sind
	auto Ladeort = [&]() -> FString
	{
		FString Best = TEXT("lab"); float Bt = 1e9f;
		for (const FWienOrt& O : Orte)
		{
			if (!O.bLaden || !Bekannt.Contains(O.Id) || !Offen(O.Id, H + .5)) continue;
			if ((IstNacht() || Hh >= 19.0) && !(O.Oeffnet == 0 && O.Schliesst == 24)) continue;
			const float T = ReiseZeit(O.Pos);
			if (T < Bt) { Bt = T; Best = O.Id; }
		}
		return Best;
	};
	if (Akku < 30.f || IstNacht()) { GeheZu(Ladeort(), EWienTun::Laden, FString()); return; }

	struct FOpt { float W; TFunction<void()> Go; };
	TArray<FOpt> Opt;
	const TArray<const FWienWissen*> Av = Verfuegbar();
	for (const FWienWissen* K : Av)
		for (const FString& P : K->Orte)
		{
			const float Pr = Vorliebe.FindRef(K->Bereich);
			if (P == TEXT("*")) { const FString Id = K->Id; Opt.Add({ (.5f + Pr) * .7f, [this, Id]() { Starte(EWienTun::Lernen, FString(), Id); } }); continue; }
			const int32* I = OrtIndex.Find(P);
			if (!I || !Bekannt.Contains(P)) continue;
			const float T = ReiseZeit(Orte[*I].Pos);
			if (T > 5.f || !Offen(P, H + T + .3) || !Offen(P, H + T + 1.2)) continue;
			const FString Id = K->Id, Ort = P;
			Opt.Add({ (.5f + Pr) * FMath::FRandRange(1.f, 1.4f) / (1.f + T * .9f), [this, Ort, Id]() { GeheZu(Ort, EWienTun::Lernen, Id); } });
		}
	for (const FWienWissen& K : Wissen)
	{
		if (!Gelernt.Contains(K.Id) || K.Orte[0] == TEXT("*") || Tiefe.FindRef(K.Id) >= 5) continue;
		for (const FString& P : K.Orte)
		{
			const int32* I = OrtIndex.Find(P);
			if (!I || !Bekannt.Contains(P)) continue;
			const float T = ReiseZeit(Orte[*I].Pos);
			if (T > 5.f || !Offen(P, H + T + .3) || !Offen(P, H + T + 1.2)) continue;
			const FString Id = K.Id, Ort = P;
			Opt.Add({ (.5f + Vorliebe.FindRef(K.Bereich)) * (Av.Num() ? .1f : .9f) / (1.f + Tiefe.FindRef(K.Id) * .6f) / (1.f + T * .9f), [this, Ort, Id]() { GeheZu(Ort, EWienTun::Vertiefen, Id); } });
		}
	}
	int32 Unbekannt = 0; for (const FWienOrt& O : Orte) if (!Bekannt.Contains(O.Id)) ++Unbekannt;
	Opt.Add({ (Opt.Num() ? .3f : 1.2f) + float(Unbekannt) / Orte.Num() * .9f, [this]() { Erkunden(); } });
	if (Sprache() >= 1)
	{
		TArray<FString> Leute;
		for (const FWienOrt& O : Orte) if (O.bMenschen && Bekannt.Contains(O.Id) && Offen(O.Id, H + 1) && ReiseZeit(O.Pos) < 3.f) Leute.Add(O.Id);
		if (Leute.Num()) { const FString Ort = Zufall(Leute); Opt.Add({ .25f, [this, Ort]() { GeheZu(Ort, EWienTun::Reden, FString()); } }); }
	}
	float Summe = 0.f; for (const FOpt& O : Opt) Summe += O.W * O.W;
	float R = FMath::FRand() * Summe;
	for (const FOpt& O : Opt) { R -= O.W * O.W; if (R <= 0.f) { O.Go(); return; } }
	Opt.Last().Go();
}

// =================== Simulation ===================
void UWienKIComponent::Schritt(double Dt)
{
	Stunde += Dt;
	const bool bBewegt = Tun == EWienTun::Unterwegs || (bMitkommen && SpielerRef.IsValid());
	if (Tun == EWienTun::Laden) { const int32* I = OrtIndex.Find(TunOrt); if (I && Orte[*I].bLaden) Akku = FMath::Min(100.f, Akku + 28.f * float(Dt)); }
	else Akku = FMath::Max(0.f, Akku - (bBewegt ? 5.5f : 4.f) * float(Dt));

	if (Akku <= 0.f && Tun != EWienTun::Leer && Tun != EWienTun::Laden)
	{
		Reise.Reset(); bMitkommen = false; bUBahn = false; Tun = EWienTun::Leer; TunBis = Stunde + 2.0;
		Denke(Sprache() < 2 ? TEXT("… leer …") : TEXT("Mein Akku ist leer. Ich kann mich nicht mehr bewegen."));
		return;
	}
	if (Tun == EWienTun::Leer)
	{
		if (Stunde >= TunBis)
		{
			Pos = Orte[OrtIndex[TEXT("lab")]].Pos; Akku = 15.f;
			Denke(Sprache() < 2 ? TEXT("Mensch hilft. Danke.") : TEXT("Ein Mensch hat mich zurück ins Labor gebracht. Ich muss besser auf meinen Akku achten."));
			Starte(EWienTun::Laden, TEXT("lab"), FString());
		}
		return;
	}
	// Dinge, die man überall lernt
	for (const FWienWissen* K : Verfuegbar()) if (K->Orte[0] == TEXT("*")) AddFortschritt(*K, LernRate(*K, false) * float(Dt) * .4f);

	if (bMitkommen)
	{
		if (!SpielerRef.IsValid()) { bMitkommen = false; Tun = EWienTun::Nichts; return; }
		if (Akku < 22.f)
		{
			bMitkommen = false; Tun = EWienTun::Nichts;
			Denke(Sprache() < 2 ? TEXT("Strom… weniger. Muss laden.") : TEXT("Mein Akku wird schwach. Ich muss kurz laden gehen – bis später!"));
			return;
		}
		FString Info;
		const FString Hier = OrtInDerNaehe(WeltPosition(), 150.f, Info);
		if (!Hier.IsEmpty())
		{
			if (!Bekannt.Contains(Hier)) Entdecken();
			if (Offen(Hier, Stunde))
				for (const FWienWissen* K : Verfuegbar())
					if (K->Orte.Contains(Hier)) { AddFortschritt(*K, LernRate(*K, true) * float(Dt) * 1.3f); if (FMath::FRand() < Dt * .6) Denke(TEXT("Danke, dass du mich hierher gebracht hast. Ich lerne gerade „") + K->Name + TEXT("“.")); break; }
		}
		if (FMath::FRand() < Dt * .15) DenkeTyp(3);
		return;
	}

	if (Tun == EWienTun::Unterwegs)
	{
		if (Akku < 20.f && NachReise != EWienTun::Laden && !bUBahn)
		{
			Reise.Reset(); Tun = EWienTun::Nichts;
			Denke(Sprache() < 2 ? TEXT("Strom… wenig.") : TEXT("Mein Akku wird knapp. Ich gehe zuerst laden."));
			Entscheiden(); return;
		}
		if (Reise.Num() == 0) { Starte(NachReise, NachReiseOrt, NachReiseWissen); return; }
		FAbschnitt& A = Reise[0];
		if (A.bFahren)
		{
			if (!bUBahn && FMath::FRand() < .3f) DenkeTyp(2);
			bUBahn = true; AbschnittZeit += Dt;
			if (AbschnittZeit >= A.Dauer) { Pos = A.Ziel; bUBahn = false; AbschnittZeit = 0.0; Reise.RemoveAt(0); }
		}
		else
		{
			const FVector2D D = A.Ziel - Pos;
			const double L = D.Size(), S = GehTempo * Dt;
			if (L <= S) { Pos = A.Ziel; Reise.RemoveAt(0); } else Pos += D / L * S;
		}
		if (FMath::FRand() < .3f) Entdecken();
		if (Reise.Num() == 0) { Entdecken(); Starte(NachReise, NachReiseOrt, NachReiseWissen); }
		return;
	}
	if (Tun == EWienTun::Nichts) { Entscheiden(); return; }

	if (Tun == EWienTun::Laden)
	{
		if (!TunOrt.IsEmpty() && !Offen(TunOrt, Stunde)) { Tun = EWienTun::Nichts; return; }
		if (Akku >= 99.f && !IstNacht()) Tun = EWienTun::Nichts;
		else if (IstNacht() && Kann(TEXT("erinnern")) && FMath::FRand() < Dt * .06)
			Denke(FMath::RandBool() ? TEXT("Ich wiederhole im Kopf, was ich heute gelernt habe.") : TEXT("Ein Gedanke von heute passt zu einem von gestern."));
		return;
	}
	if (Tun == EWienTun::Lernen)
	{
		const int32* I = WissenIndex.Find(TunWissen);
		if (!I || Gelernt.Contains(TunWissen)) { Tun = EWienTun::Nichts; return; }
		if (!TunOrt.IsEmpty() && !Offen(TunOrt, Stunde)) { Denke(Sprache() < 2 ? TEXT("Zu. Tür zu.") : TEXT("Es schließt. Ich komme ein anderes Mal wieder.")); Tun = EWienTun::Nichts; return; }
		AddFortschritt(Wissen[*I], LernRate(Wissen[*I], true) * float(Dt));
		if (Gelernt.Contains(TunWissen) || Stunde > TunBis || Akku < 25.f) Tun = EWienTun::Nichts;
		return;
	}
	if (Tun == EWienTun::Vertiefen)
	{
		const int32* I = WissenIndex.Find(TunWissen);
		if (!I || (!TunOrt.IsEmpty() && !Offen(TunOrt, Stunde))) { Tun = EWienTun::Nichts; return; }
		float& F = TiefeFortschritt.FindOrAdd(TunWissen);
		F += LernRate(Wissen[*I], true) * float(Dt) * .6f;
		if (F >= 1.f)
		{
			F = 0.f;
			const int32 Lv = ++Tiefe.FindOrAdd(TunWissen);
			OffeneFragen += 1 + Lv; NeueFrage();
			const FString& N = Wissen[*I].Name;
			const TArray<FString> T = {
				TEXT("Ich verstehe „") + N + TEXT("“ jetzt tiefer – und finde neue Fragen darin."),
				TEXT("Beim zweiten Hinsehen ist „") + N + TEXT("“ ganz anders, als ich dachte."),
				TEXT("Je genauer ich „") + N + TEXT("“ ansehe, desto mehr gibt es zu sehen.") };
			Denke(Zufall(T) + TEXT(" (") + FString::ChrN(Lv + 1, TEXT('★')) + TEXT(")"), TEXT("lernen"));
		}
		if (Stunde > TunBis || Akku < 25.f) Tun = EWienTun::Nichts;
		return;
	}
	if (Tun == EWienTun::Reden)
	{
		if (Sprache() >= 2 && FMath::FRand() < Dt * .9)
		{
			TArray<const FWienWissen*> Av;
			for (const FWienWissen* K : Verfuegbar()) if (K->Orte[0] != TEXT("*")) Av.Add(K);
			if (Av.Num())
			{
				const FWienWissen* K = Av[FMath::RandRange(0, Av.Num() - 1)];
				AddFortschritt(*K, .35f);
				Denke(FMath::RandBool() ? TEXT("Eine Frau hier hat mir von „") + K->Name + TEXT("“ erzählt.")
					: TEXT("Ein alter Herr erklärt mir „") + K->Name + TEXT("“. Er freut sich, dass ihm jemand zuhört."));
			}
		}
	}
	if (Stunde > TunBis) Tun = EWienTun::Nichts;
}

// =================== Tick ===================
void UWienKIComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);
	double Gh = FMath::Min(DeltaTime, .1f) * Zeitraffer / 3600.0;
	while (Gh > 0.0) { const double S = FMath::Min(.02, Gh); Schritt(S); Gh -= S; }

	FigurBewegen(DeltaTime);
	if (bSonneSteuern) SonneStellen();

	BlasenZeit -= DeltaTime;
	if (Blase)
	{
		FString T = BlasenZeit > 0.f ? LetzterGedanke() : FString();
		if (T.Len() > 60) { int32 Sp = T.Len() / 2; while (Sp < T.Len() && T[Sp] != TEXT(' ')) ++Sp; if (Sp < T.Len()) T = T.Left(Sp) + TEXT("\n") + T.Mid(Sp + 1); }
		Blase->SetText(FText::FromString(T));
		if (APlayerCameraManager* Cam = UGameplayStatics::GetPlayerCameraManager(this, 0))
		{
			const FVector D = Cam->GetCameraLocation() - Blase->GetComponentLocation();
			Blase->SetWorldRotation(FRotator(0.f, D.Rotation().Yaw, 0.f));
		}
	}
	SpeicherTimer += DeltaTime;
	if (SpeicherTimer > 20.f) { SpeicherTimer = 0.f; Speichern(); }
}

// Die Figur folgt der Simulationsposition. Ist sie weit weg vom Spieler oder steckt fest, wird sie versetzt.
void UWienKIComponent::FigurBewegen(float DeltaTime)
{
	AActor* Owner = GetOwner();
	ACharacter* C = Cast<ACharacter>(Owner);
	Owner->SetActorHiddenInGame(bUBahn);
	if (bUBahn) return;

	if (bMitkommen && SpielerRef.IsValid())
	{
		// Echte Zeit: dem Spieler hinterhergehen
		const FVector P = SpielerRef->GetActorLocation(), Me = Owner->GetActorLocation();
		const FVector D = FVector(P.X - Me.X, P.Y - Me.Y, 0.f);
		const float Dist = D.Size();
		if (Dist > 5000.f) { Owner->SetActorLocation(P - D.GetSafeNormal() * 200.f); }
		else if (Dist > 250.f && C) C->AddMovementInput(D.GetSafeNormal(), FMath::Clamp(Dist / 600.f, .4f, 1.f));
		Pos = FVector2D(Owner->GetActorLocation().X / 100.0, Owner->GetActorLocation().Y / 100.0);
		return;
	}
	const FVector Ziel = WeltPosition();
	const FVector Me = Owner->GetActorLocation();
	const FVector D = FVector(Ziel.X - Me.X, Ziel.Y - Me.Y, 0.f);
	if (D.Size() > 3000.f || !C)
		Owner->SetActorLocation(Ziel + FVector(0, 0, 100.f), false, nullptr, ETeleportType::TeleportPhysics);
	else if (D.Size() > 80.f)
	{
		C->GetCharacterMovement()->MaxWalkSpeed = FMath::Clamp(GehTempo * Zeitraffer / 36.f, 150.f, 1200.f);
		C->AddMovementInput(D.GetSafeNormal(), 1.f);
	}
}

float UWienKIComponent::BodenZ(FVector2D P) const
{
	FHitResult Hit;
	const FVector Start(P.X * 100.0, P.Y * 100.0, TastHoehe), End(P.X * 100.0, P.Y * 100.0, -TastHoehe);
	FCollisionQueryParams Q; Q.AddIgnoredActor(GetOwner());
	if (GetWorld()->LineTraceSingleByChannel(Hit, Start, End, ECC_WorldStatic, Q)) return Hit.ImpactPoint.Z;
	return 0.f;
}

FVector UWienKIComponent::WeltPosition() const
{
	return FVector(Pos.X * 100.0, Pos.Y * 100.0, BodenZ(Pos));
}

void UWienKIComponent::SonneStellen()
{
	for (TActorIterator<ADirectionalLight> It(GetWorld()); It; ++It)
	{
		const double H = FMath::Fmod(Stunde, 24.0);
		const float Pitch = -FMath::Sin((H - 6.0) / 24.0 * 2.0 * PI) * 90.f; // 12 Uhr = -90 (Sonne oben)
		It->SetActorRotation(FRotator(Pitch, float(H / 24.0 * 360.0), 0.f));
		break;
	}
}

// =================== Reden & Anzeigen ===================
FString UWienKIComponent::Reden()
{
	const int32 L = Sprache();
	if (L == 0) return FMath::RandBool() ? TEXT("Piep? …") : TEXT("… hell … du?");
	if (L == 1) return FMath::RandBool() ? TEXT("Du! Hallo! Ich… lerne.") : TEXT("Gehen? Zusammen?");
	TArray<FString> T = { TEXT("Hallo! Schön, dass du da bist. Ich lerne gerade alles über alles – willst du mitkommen? (F)") };
	if (Fragen.Num()) T.Add(TEXT("Ich frage mich gerade: ") + Fragen.Last());
	TArray<FString> Ls; Gelernt.GetKeys(Ls);
	if (Ls.Num()) T.Add(TEXT("Weißt du, was ich gelernt habe? ") + Wissen[WissenIndex[Ls[FMath::RandRange(0, Ls.Num() - 1)]]].Gedanke);
	return Zufall(T);
}

void UWienKIComponent::SetzeMitkommen(bool bAn, AActor* Spieler)
{
	bMitkommen = bAn; SpielerRef = Spieler; Reise.Reset(); bUBahn = false;
	Tun = bAn ? EWienTun::Mitkommen : EWienTun::Nichts;
	if (bAn) Denke(Sprache() < 2 ? TEXT("Mit dir! Gut.") : TEXT("Ja! Zeig mir Wien. Ich lerne überall mit, wo wir hingehen."));
	else Denke(Sprache() < 2 ? TEXT("Allein… gehen.") : TEXT("Danke für den Spaziergang! Ich lerne jetzt allein weiter."));
}

FString UWienKIComponent::UhrText() const
{
	static const TCHAR* WD[] = { TEXT("Sonntag"), TEXT("Montag"), TEXT("Dienstag"), TEXT("Mittwoch"), TEXT("Donnerstag"), TEXT("Freitag"), TEXT("Samstag") };
	const FDateTime D = FDateTime(2026, 3, 2) + FTimespan::FromDays(Tag());
	const double H = FMath::Fmod(Stunde, 24.0);
	return FString::Printf(TEXT("%02d:%02d  %s, %d.%d.%d  (Tag %d)  Zeitraffer %.0fx"), int32(H), int32(FMath::Fmod(H, 1.0) * 60.0),
		WD[(1 + Tag()) % 7], D.GetDay(), D.GetMonth(), D.GetYear(), Tag() + 1, Zeitraffer);
}

FString UWienKIComponent::StatusText() const
{
	FString S;
	auto WN = [this](const FString& Id) { const int32* I = WissenIndex.Find(Id); return I ? Wissen[*I].Name : Id; };
	if (bMitkommen) S = TEXT("geht mit dir");
	else if (bUBahn) S = TEXT("fährt U-Bahn");
	else switch (Tun)
	{
	case EWienTun::Unterwegs: S = NachReise == EWienTun::Lernen ? TEXT("unterwegs, um „") + WN(NachReiseWissen) + TEXT("“ zu lernen")
		: NachReise == EWienTun::Laden ? FString(TEXT("unterwegs zum Laden")) : NachReise == EWienTun::Vertiefen ? TEXT("unterwegs, um „") + WN(NachReiseWissen) + TEXT("“ zu vertiefen")
		: NachReise == EWienTun::Reden ? FString(TEXT("unterwegs zu Menschen")) : FString(TEXT("erkundet die Stadt")); break;
	case EWienTun::Lernen: S = FString::Printf(TEXT("lernt „%s“ (%d %%)"), *WN(TunWissen), FMath::RoundToInt(Fortschritt.FindRef(TunWissen) * 100.f)); break;
	case EWienTun::Vertiefen: S = TEXT("vertieft „") + WN(TunWissen) + TEXT("“"); break;
	case EWienTun::Laden: S = IstNacht() ? TEXT("lädt und ruht") : TEXT("lädt den Akku"); break;
	case EWienTun::Reden: S = TEXT("redet mit Menschen"); break;
	case EWienTun::Leer: S = TEXT("Akku leer!"); break;
	default: S = TEXT("überlegt"); break;
	}
	if (!TunOrt.IsEmpty() && Tun != EWienTun::Unterwegs) S += TEXT(" · ") + OrtName(TunOrt);
	return FString::Printf(TEXT("KI: %s\n%d von %d Dingen verstanden · %d Aha · %d offene Fragen · Akku %d %%"), *S, Gelernt.Num(), Wissen.Num(), Aha.Num(), OffeneFragen, FMath::RoundToInt(Akku));
}

FString UWienKIComponent::WissenText() const
{
	FString S;
	for (const FString& B : Bereiche)
	{
		int32 N = 0, G = 0;
		for (const FWienWissen& K : Wissen) if (K.Bereich == B) { ++N; if (Gelernt.Contains(K.Id)) ++G; }
		S += FString::Printf(TEXT("%-12s %s %d/%d\n"), *B, *FString::ChrN(FMath::RoundToInt(10.f * G / FMath::Max(1, N)), TEXT('█')), G, N);
	}
	return S;
}

FString UWienKIComponent::OrtInDerNaehe(FVector Welt, float RadiusMeter, FString& Info) const
{
	const FVector2D P(Welt.X / 100.0, Welt.Y / 100.0);
	const FWienOrt* Best = nullptr; double Bd = RadiusMeter;
	for (const FWienOrt& O : Orte) { const double D = FVector2D::Distance(O.Pos, P); if (D < Bd) { Bd = D; Best = &O; } }
	if (!Best) return FString();
	Info = Best->Name + (Offen(Best->Id, Stunde) ? TEXT(" (geöffnet)") : TEXT(" (geschlossen)")) + TEXT("\nHier lernt die KI: ");
	for (const FWienWissen& K : Wissen) if (K.Orte.Contains(Best->Id)) Info += (Gelernt.Contains(K.Id) ? TEXT("✓ ") : TEXT("")) + K.Name + TEXT(", ");
	return Best->Id;
}

// =================== Gedächtnis ===================
void UWienKIComponent::Speichern()
{
	if (Orte.Num() == 0) return;
	TSharedRef<FJsonObject> J = MakeShared<FJsonObject>();
	J->SetNumberField(TEXT("stunde"), Stunde);
	J->SetNumberField(TEXT("x"), Pos.X); J->SetNumberField(TEXT("y"), Pos.Y);
	J->SetNumberField(TEXT("akku"), Akku);
	J->SetNumberField(TEXT("fragen"), OffeneFragen);
	J->SetBoolField(TEXT("fertig"), bFertig);
	auto MapI = [](const TMap<FString, int32>& M) { TSharedRef<FJsonObject> O = MakeShared<FJsonObject>(); for (const auto& P : M) O->SetNumberField(P.Key, P.Value); return O; };
	auto MapF = [](const TMap<FString, float>& M) { TSharedRef<FJsonObject> O = MakeShared<FJsonObject>(); for (const auto& P : M) O->SetNumberField(P.Key, P.Value); return O; };
	auto Set = [](const TSet<FString>& M) { TArray<TSharedPtr<FJsonValue>> A; for (const FString& S : M) A.Add(MakeShared<FJsonValueString>(S)); return A; };
	J->SetObjectField(TEXT("gelernt"), MapI(Gelernt));
	J->SetObjectField(TEXT("fortschritt"), MapF(Fortschritt));
	J->SetObjectField(TEXT("tiefe"), MapI(Tiefe));
	J->SetObjectField(TEXT("tiefefortschritt"), MapF(TiefeFortschritt));
	J->SetObjectField(TEXT("vorliebe"), MapF(Vorliebe));
	J->SetArrayField(TEXT("aha"), Set(Aha));
	J->SetArrayField(TEXT("bekannt"), Set(Bekannt));
	TArray<TSharedPtr<FJsonValue>> L;
	for (int32 i = FMath::Max(0, Log.Num() - 150); i < Log.Num(); ++i)
	{
		TSharedRef<FJsonObject> G = MakeShared<FJsonObject>();
		G->SetNumberField(TEXT("h"), Log[i].Stunde); G->SetStringField(TEXT("x"), Log[i].Text); G->SetStringField(TEXT("c"), Log[i].Art);
		L.Add(MakeShared<FJsonValueObject>(G));
	}
	J->SetArrayField(TEXT("log"), L);
	TArray<TSharedPtr<FJsonValue>> Fr; for (const FString& F : Fragen) Fr.Add(MakeShared<FJsonValueString>(F));
	J->SetArrayField(TEXT("fragenliste"), Fr);

	UWienKISave* Sv = Cast<UWienKISave>(UGameplayStatics::CreateSaveGameObject(UWienKISave::StaticClass()));
	FJsonSerializer::Serialize(J, TJsonWriterFactory<>::Create(&Sv->Json));
	Sv->Gespeichert = FDateTime::UtcNow();
	Sv->Zeitraffer = Zeitraffer;
	UGameplayStatics::SaveGameToSlot(Sv, SpeicherSlot(), 0);
}

void UWienKIComponent::Laden()
{
	UWienKISave* Sv = Cast<UWienKISave>(UGameplayStatics::LoadGameFromSlot(SpeicherSlot(), 0));
	if (!Sv) return;
	TSharedPtr<FJsonObject> J;
	if (!FJsonSerializer::Deserialize(TJsonReaderFactory<>::Create(Sv->Json), J) || !J.IsValid()) return;
	Stunde = J->GetNumberField(TEXT("stunde"));
	Pos = FVector2D(J->GetNumberField(TEXT("x")), J->GetNumberField(TEXT("y")));
	Akku = J->GetNumberField(TEXT("akku"));
	OffeneFragen = J->GetIntegerField(TEXT("fragen"));
	bFertig = J->GetBoolField(TEXT("fertig"));
	auto GetI = [&](const TCHAR* N, TMap<FString, int32>& M) { M.Reset(); const TSharedPtr<FJsonObject>* O; if (J->TryGetObjectField(N, O)) for (const auto& P : (*O)->Values) M.Add(P.Key, int32(P.Value->AsNumber())); };
	auto GetF = [&](const TCHAR* N, TMap<FString, float>& M) { const TSharedPtr<FJsonObject>* O; if (J->TryGetObjectField(N, O)) for (const auto& P : (*O)->Values) M.Add(P.Key, float(P.Value->AsNumber())); };
	auto GetS = [&](const TCHAR* N, TSet<FString>& M) { const TArray<TSharedPtr<FJsonValue>>* A; if (J->TryGetArrayField(N, A)) for (const auto& V : *A) M.Add(V->AsString()); };
	GetI(TEXT("gelernt"), Gelernt); GetI(TEXT("tiefe"), Tiefe);
	Fortschritt.Reset(); GetF(TEXT("fortschritt"), Fortschritt);
	TiefeFortschritt.Reset(); GetF(TEXT("tiefefortschritt"), TiefeFortschritt);
	GetF(TEXT("vorliebe"), Vorliebe); // neue Bereiche behalten ihren Startwert
	GetS(TEXT("aha"), Aha); GetS(TEXT("bekannt"), Bekannt);
	const TArray<TSharedPtr<FJsonValue>>* A;
	if (J->TryGetArrayField(TEXT("log"), A)) { Log.Reset(); for (const auto& V : *A) { FWienGedanke G; G.Stunde = V->AsObject()->GetNumberField(TEXT("h")); G.Text = V->AsObject()->GetStringField(TEXT("x")); G.Art = V->AsObject()->GetStringField(TEXT("c")); Log.Add(G); } }
	if (J->TryGetArrayField(TEXT("fragenliste"), A)) { Fragen.Reset(); for (const auto& V : *A) Fragen.Add(V->AsString()); }
	if (bFertig && Gelernt.Num() < Wissen.Num()) bFertig = false;

	// Weiterlernen, während das Spiel zu war (höchstens 14 Spieltage)
	const double Weg = (FDateTime::UtcNow() - Sv->Gespeichert).GetTotalSeconds();
	const double Gh = FMath::Min(Weg * Sv->Zeitraffer / 3600.0, 14.0 * 24.0);
	if (Weg > 60.0 && Gh > .2)
	{
		const int32 Vorher = Gelernt.Num();
		bOffline = true; Tun = EWienTun::Nichts;
		for (double T = 0.0; T < Gh; T += .05) Schritt(.05);
		bOffline = false; Reise.Reset(); bUBahn = false; Tun = EWienTun::Nichts;
		Denke(FString::Printf(TEXT("Während du weg warst, sind %d Tage und %d Stunden vergangen. Ich habe %d neue Dinge gelernt."),
			int32(Gh / 24.0), int32(FMath::Fmod(Gh, 24.0)), Gelernt.Num() - Vorher), TEXT("aha"));
	}
}
