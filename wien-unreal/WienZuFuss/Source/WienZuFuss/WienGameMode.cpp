#include "WienGameMode.h"
#include "WienSpieler.h"
#include "WienHUD.h"

AWienGameMode::AWienGameMode()
{
	DefaultPawnClass = AWienSpieler::StaticClass();
	HUDClass = AWienHUD::StaticClass();
}
