#include "WienHUD.h"
#include "WienSpieler.h"
#include "WienKIComponent.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Engine/Font.h"

void AWienHUD::Box(float X, float Y, float W, float H)
{
	FCanvasTileItem T(FVector2D(X, Y), FVector2D(W, H), FLinearColor(0.f, 0.f, 0.f, .55f));
	T.BlendMode = SE_BLEND_Translucent;
	Canvas->DrawItem(T);
}

void AWienHUD::Zeilen(const FString& Text, float X, float& Y, FLinearColor C, float Skala, int32 Max)
{
	UFont* F = GEngine->GetMediumFont();
	TArray<FString> Teile; Text.ParseIntoArray(Teile, TEXT("\n"), false);
	for (FString Z : Teile)
	{
		while (Z.Len() > 0)
		{
			FString Stueck = Z;
			if (Z.Len() > Max) { int32 Sp = Max; while (Sp > 0 && Z[Sp] != TEXT(' ')) --Sp; if (Sp == 0) Sp = Max; Stueck = Z.Left(Sp); Z = Z.Mid(Sp + 1); }
			else Z.Empty();
			DrawText(Stueck, C, X, Y, F, Skala);
			Y += 20.f * Skala;
		}
	}
}

void AWienHUD::DrawHUD()
{
	Super::DrawHUD();
	AWienSpieler* S = Cast<AWienSpieler>(GetOwningPawn());
	if (!S) return;
	UWienKIComponent* K = S->FindeKI();
	float Y = 22.f;
	Box(12, 12, 560, 150);
	if (K)
	{
		Zeilen(K->UhrText(), 24, Y, FLinearColor::White, 1.1f);
		Zeilen(K->StatusText(), 24, Y, FLinearColor(1.f, .85f, .7f));
		const float D = FVector::Dist(K->GetOwner()->GetActorLocation(), S->GetActorLocation()) / 100.f;
		Zeilen(FString::Printf(TEXT("Entfernung zur KI: %.0f m · Seehöhe: %.0f m"), D, S->GetActorLocation().Z / 100.f + 395.f), 24, Y, FLinearColor(.8f, .8f, .8f));
		Zeilen(TEXT("„") + K->LetzterGedanke() + TEXT("“"), 24, Y, FLinearColor(.75f, .95f, 1.f), 1.f, 70);
		FString Info;
		if (!K->OrtInDerNaehe(S->GetActorLocation(), 110.f, Info).IsEmpty())
		{
			float Y2 = Canvas->ClipY - 130.f; Box(12, Y2 - 10, 620, 120);
			Zeilen(Info, 24, Y2, FLinearColor(.85f, 1.f, .85f), 1.f, 75);
		}
	}
	if (S->MeldungZeit > 0.f)
	{
		float Y3 = Canvas->ClipY * .62f; Box(Canvas->ClipX * .2f, Y3 - 10, Canvas->ClipX * .6f, 70);
		Zeilen(S->Meldung, Canvas->ClipX * .2f + 14, Y3, FLinearColor::White, 1.1f, 80);
	}
	if (S->bTagebuch && K)
	{
		const float X = Canvas->ClipX - 620.f; float Y4 = 20.f;
		Box(X - 12, 10, 610, Canvas->ClipY - 20);
		Zeilen(TEXT("Wissen der KI"), X, Y4, FLinearColor::White, 1.2f);
		Zeilen(K->WissenText(), X, Y4, FLinearColor(.9f, .9f, .9f));
		Zeilen(TEXT("Tagebuch"), X, Y4, FLinearColor::White, 1.2f);
		const TArray<FWienGedanke> L = K->Tagebuch();
		for (int32 i = L.Num() - 1; i >= 0 && Y4 < Canvas->ClipY - 40.f; --i)
		{
			const FLinearColor C = L[i].Art == TEXT("aha") ? FLinearColor(.85f, .6f, 1.f) : L[i].Art == TEXT("lernen") ? FLinearColor(.6f, 1.f, .7f) : FLinearColor::White;
			Zeilen(FString::Printf(TEXT("Tag %d %02d:%02d  "), int32(L[i].Stunde / 24.f) + 1, int32(FMath::Fmod(L[i].Stunde, 24.f)), int32(FMath::Fmod(L[i].Stunde, 1.f) * 60.f)) + L[i].Text, X, Y4, C, .9f, 72);
		}
	}
	float Yh = Canvas->ClipY - 26.f;
	DrawText(TEXT("WASD gehen · Shift laufen · Maus umsehen · Rad Zoom · E reden · F mitnehmen · K Tagebuch · T Zeitraffer · J zur KI"), FLinearColor(1, 1, 1, .8f), Canvas->ClipX - 900.f, Yh, GEngine->GetSmallFont());
}
