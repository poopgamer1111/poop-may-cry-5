# POOP MAY CRY 5 — KUPSZTAL TRIGGER (Dark Souls 3 × DMC5 Edition)

Mroczny **Dark Gothic Fantasy** 3D Action-Slasher łączący taktyczną walkę **Dark Souls 3 / Elden Ringa** (2× HP wrogów, hit-stun lock, 1,0 s zamachy flankerów przerywające combo, stamina, poise, Kontra z Bloku, Egzekucja Krytyczna) z płynnością i ciężarem **Devil May Cry 5**, zbudowany w **Godot 4.4.1 (Forward+ Vulkan)**.

## System Walki: Ciężkie 10-Ciosowe Combo & Taktyka Anti-Mash
- **Brak lewitacji podczas ataków naziemnych**: odizolowane warstwy kolizji (`gracz = 2`, `wrogowie = 4`, `świat = 1`), blokada osi Y i twarda kotwica podłogi (`y = 0.0`) oraz analityczne 2-kościowe uziemienie stóp w `HeroAnimator.gd`.
- **Mięsiste, 10-ciosowe combo miecza (`combo_1..10`)**:
  - Wolniejsze, bardziej wyraziste czasy trwania (`0.40s–0.62s`), rosnący mnożnik (`1.05×–2.85×`), mocny `hitstop` (`65–115 ms`), podwójne łuki cięć na `combo_7/8/10` i fala uderzeniowa pchnięcia na `combo_9`.
  - **Naprawiony kierunek fal z miecza (`PlayerWaveShot`)**: fale pazurów (`Q`) i fali energii obracają się zgodnie z wektorem lotu (`atan2`) i dokładnym kątem cięcia (`tilt_z_deg`, `rev`), bez losowego rozrzutu.
- **Taktyczna walka anty-mash (`DmcToiletEnemy3D.gd`)**:
  - Wrogowie mają **2× większe HP**, wymagając świadomej kontroli tłumu.
  - **Hit-Stun Lock**: regularny przeciwnik, którego aktywnie bijesz, ma natychmiast przerywany `WINDUP`/`ATTACK` i przechodzi w `STAGGER` (`>= 0.72s`) — nie może Cię uderzyć.
  - **1,0 s zamachy flankerów (bez spamu AoE na ziemi)**: niebici wrogowie z flanki wykonują długie, czytelne zamachy bronią białą (`>= 1.00s` z karmazynowym błyskiem `0.30s` przed trafieniem i wyłączonym okręgiem AoE na ziemi). Niezablokowane trafienie **zadaje obrażenia i przerywa/resetuje Twoje combo** (`"PRZERWANE COMBO!"`).

## Pierwsza Liniowa Mapa: *Droga Popielnej Katedry* (165 m, styl DS3)
- Liniowy pół-otwarty świat (`Z = +64 .. -98`) w `GothicWorldBuilder.gd`:
  1. **Brama Wyjścia** (bezpieczny start i Posąg Boskości)
  2. **Obozowisko I — Ruiny Strażnicy** (`7` wrogów)
  3. **Most Popiołów**
  4. **Obozowisko II — Dziedziniec Kultu** (`9` wrogów)
  5. **Obozowisko III — Brama Przedtronowa** (`8` elitarnych wrogów)
  6. **Mglista Brama Bossa** (`Z = -58`, otwiera się po oczyszczeniu 3 obozowisk — pasek postępu `Obozowiska: X / 24`)
  7. **Katedra Zagłady** — arena Bossa z witrażową rozetą (`BOSS` aktywuje się po wejściu do Katedry).
- Mokry bruk (`wet_cobble.gdshader`), prawdziwe wolumetryczne mgły przyziemne **`FogVolume`** (`fog_low_mist.gdshader`), migoczące koksowniki, sztandary i zniszczalne urny.

## Sanktuarium Popiołów (Lobby) & Gotyckie UI 9-Slice
- Przebudowane **Sanktuarium Popiołów** (`SanctuaryHubBuilder.gd`): centralne ognisko z wbitym mieczem, witrażowa rozeta nad Portalem Wyprawy oraz **3 rzeźbionych NPC `.glb`**:
  - **Kupiec Relikwii** (`[E]` bronie, zbroje, talizmany)
  - **Kowal Popiołów** (`[E]` ulepszenia EQ)
  - **Arcymag Otchłani** (`[E]` 5 epickich skilli DMC5)
- **Kompletna przebudowa UI (`GothicUiTheme.gd`)**: 8 proceduralnych tekstur 9-slice (`game/assets/textures/ui/`) z miedziano-złotymi narożnikami, ramkami pasków i separatorami na całym HUD, sklepie, modalu boskości i menu pauzy. Wszystkie **5 epickich skilli** (`100 / 150 / 200 / 250 / 300` monet) mieści się naraz w oknie sklepu bez przycinania.

## Startowy Zestaw, Ekonomia & 5 Epickich Skilli (DMC5)
- Start: **0 monet**, **Miecz z Kupy `[1]`**, **`LPM`** (10-ciosowe combo), **`PPM`** (*Wir Miecza 360° AoE*), **`Q`** (*Pazury Otchłani*, 3 wyrównane fale AoE, CD `2,5s`).
- Drop monet 3D: zwykły przeciwnik **`3–5`**, Boss **`100–120`**.
- Sklep (5 epickich technik): `[E]` Widmowe Przebicie (`100`), `[R]` Krwawy Cyklon Ostrzy (`150`), `[C]` Rozdarcie Wymiaru (`200`), `[T]` Deszcz Ostrzy Otchłani (`250`), `[X]` Apokalipsa Kupsztala (`300`).

## Sterowanie
| Klawisz | Akcja |
| --- | --- |
| `W / A / S / D` | Ruch postaci (+ Turbo Sprint) |
| `Mysz` | Obrót kamery (+ szybki ruch w Lock-On zmienia cel) |
| `LPM` | Ciężkie 10-ciosowe combo mieczem |
| `PPM` | **Wir Miecza 360° AoE** (w powietrzu: `Helm Breaker`) |
| `Q` | Startowy skill: **Pazury Otchłani** (3 wyrównane fale AoE, CD `2,5s`) |
| `E / R / C / T / X` | 5 epickich skilli ze sklepu (`100 / 150 / 200 / 250 / 300` monet) |
| `E / F` na ogłuszonym wrogu | **Critical Riposte** (`Egzekucja Krytyczna!`) |
| `E` w Sanktuarium | NPC (**Kupiec Relikwii** / **Kowal Popiołów** / **Arcymag Otchłani**) lub **Portal Wyprawy** |
| `Shift` / `2×Shift` lub `Ctrl` | Quickstep Dash / **Dodge Roll** |
| `G` / `Alt` | Królewska Garda (Blok / Parowanie / `Guard Counter` / Uwolnienie 3/3) |
| `1 / 2 / 3` | Zmiana odblokowanej broni |
| `Spacja` / `V` / `Z` / `Tab` | Skok / Kupsztal Trigger / Prowokacja / Lock-On (w Hubie: Sklep) |
| `Esc` / `B` / `H` | Pauza / Sklep (Hub) lub Posąg (Arena) / Lista Ciosów |
