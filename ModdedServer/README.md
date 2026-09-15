# Modded — dorobione serwerowe handlery

Pliki serwerowe uzupełniające panel administracyjny z `admins.rbxm`.
Panel składa się z trzech części, które komunikują się przez moduł `Net`
(`ReplicatedStorage.Packages.Net`, tworzy `RemoteEvent`/`RemoteFunction` na żądanie):

| Część | Zawartość | Gdzie trafia w Studio |
|---|---|---|
| `Admin` (ScreenGui) | LocalScripty klienta (przyciski wołające remoty) | `StarterGui` |
| `Modded` (folder) | serwerowe `Script`y obsługujące remoty | `ServerScriptService` |
| `Net` | moduł + definicje remotów | `ReplicatedStorage.Packages` |

## Co tu jest

Audyt panelu wykazał, że z 77 remotów wołanych przez GUI **10** nie miało
żadnej obsługi po stronie serwera. Zgodnie z ustaleniem pominięto te, które
wymagają modułów nieobecnych w grze (`PersonaName`, `AdminSkins`,
`CustomMutations`, `LuckCreatorConfig`, `LiveSoccerTeams`, `CountryFlagIcons`)
— czyli: `SetUsername`, `SaveDesign`, `CreateCustomMutation`,
`DeleteCustomMutation`, `CreateCustomLuck`, `LiveSoccerScore`, `FakeRequests`.

Dorobione, oparte **wyłącznie o serwisy już istniejące w grze**:

| Plik | Obsługiwane remoty | Zależność w grze |
|---|---|---|
| `BrainrotTraderCompat.server.lua` | `BrainrotTraderService/SetRecipe`, `BrainrotTraderService/RemoveRecipe` | `SSS.Services.BrainrotTraderService` (`:SetCustomRecipe`, `:RemoveRecipe`), `RS.Datas.Animals` |
| `SpawnMachineCompat.server.lua` | `AdminService/SpawnMachine` | `SSS.Services.FuseMachineService` (`:SetMachineType`), `ServerStorage.Modules.FuseData`, modele w `workspace` |
| `LosBrainrotCreatorFix.server.lua` | `CreateLosBrainrot` (**poprawka**) | `SSS.Services.AnimalService` (`spawnAnimalInBase`), `RS.Datas.Animals` |

### Poprawka „Los Brainrots creator"

Remote `CreateLosBrainrot` już istniał w `ModdedCompatibility`, ale był
zabugowany. Klient woła go z 8 argumentami
`(brainroty, nazwa, cena, generacja, mutacja, traity, rarity, 1of1)`, a stary
handler czytał `(brainrot, _, _, mutation, traits)` — brał generację jako
mutację, mutację jako traity, wysyłał całe „A, B, C" jako jedną nazwę animala
(więc nic się nie spawnowało) i ignorował cenę oraz generację.

`LosBrainrotCreatorFix` rejestruje **poprawny** handler dla tego samego
remote'a. Uruchamia się po `ModdedCompatibility` i nadpisuje `OnServerInvoke`,
więc niczego nie trzeba usuwać — wystarczy dodać ten plik. Rozbija listę
brainrotów, mapuje nazwy/DisplayName na klucze danych, poprawnie interpretuje
mutację + traity (jako tabelę) oraz przekazuje `OverrideGeneration` i
`OverrideCost` do `AnimalService.spawnAnimalInBase`.

Oba używają tej samej bramki uprawnień co istniejący `ModdedCompatibility`
(`RS.Shared.AdminConfig.AdminIds` + `game.CreatorId`) i tego samego wzorca
`bind(name, callback)` z obsługą błędów przez `pcall`.

## Instalacja

1. Wrzuć oba pliki `*.server.lua` do folderu **`Modded`** w `ServerScriptService`
   (obok istniejących `ModdedCompatibility`, `Spawn Brainrot` itd.) jako zwykłe
   `Script`y (nazwa bez rozszerzenia `.server.lua`).
2. Upewnij się, że w grze istnieją:
   - `ReplicatedStorage.Packages.Net`
   - `ReplicatedStorage.Shared.AdminConfig` (z polem `AdminIds`)
   - `ReplicatedStorage.Datas.Animals`
   - `ServerScriptService.Services.BrainrotTraderService`
   - `ServerScriptService.Services.FuseMachineService`
   - `ServerStorage.Modules.FuseData` (opcjonalnie — bez niego zakładka fuzji
     zwróci czytelny komunikat zamiast działać).
3. Panel GUI (`Admin`) → `StarterGui`.

Skrypty nie wymagają żadnej dodatkowej konfiguracji — remoty tworzą się same
przy pierwszym `Net:RemoteFunction(...)`.
