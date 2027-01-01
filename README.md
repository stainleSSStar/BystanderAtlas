# BystanderAtlas

## Wspolne pryzmatyczne motywy okien

Trzy identyczne motywy sa dostepne we wszystkich osmiu dodatkach Bystander: **Pryzmat: Aurora**, **Pryzmat: Orbity**, **Pryzmat: Fala**. Maja zaokraglone wielokolorowe ramki, gladkie ciemne tlo i pasujace panele konfiguracji, menu, przyciski, pola oraz przelaczniki.

Wybor: `/batlas -> ikona opcji -> Motyw`. Pierwsze trzy klikniecia po klasycznym motywie wybieraja Aurore, Orbity i Fale. Lacznie jest 49 motywow; poprzednie pozostaly dostepne. Kazdy addon zapisuje wybor osobno: ustaw te sama nazwe w pozostalych, aby ujednolicic UI. Po podmianie folderow uruchom klienta gry od nowa, aby wczytal nowe tekstury.

[Podglad trzech motywow okien](docs/prism-windows.png), renderowany poza gra z prawdziwych ramek dodatku. Testy funkcjonalne i `python tests/test_prism_windows.py` sprawdzaja implementacje; wyglad w kliencie gry wymaga jeszcze oceny. `python tools/preview_prism_windows.py` odswieza podglad.

Dodatek do **World of Warcraft Wrath of the Lich King 3.3.5a** (build 12340). Laczy to, co robia Atlas i AtlasLoot: mapa instancji z zaznaczonymi bossami, a obok loot kazdego z nich. Ani Atlas, ani AtlasLoot nie sa potrzebne.

- 75 instancji Classic, TBC i WotLK, 109 map, klikalne znaczniki bossow, wejsc i postaci
- loot dla 10, 25, 10 HC, 25 HC albo Normal i Heroic, z szansami i cenami
- szukanie bossow i przedmiotow z przejsciem do miejsca na mapie
- lista zyczen postaci z gwiazdkami na mapach, filtr "tylko dla mojej klasy"
- zawody, zestawy, emblematy, PvP, reputacje, wydarzenia i bossowie na swiecie

**[Pobierz dodatek z najnowszego wydania](https://github.com/stainleSSStar/BystanderAtlas/releases/latest)** / [Instrukcja](BystanderAtlas/README.txt) / [Kod Lua](BystanderAtlas)

![Mapa i loot bossa](docs/mapa.png)
![Blackrock Depths](docs/dungeon.png)
![Szukanie przedmiotu](docs/szukaj.png)
![Lista zyczen](docs/lista.png)
![Nagrody za emblematy](docs/zestawy.png)

*Podglad wygenerowany poza gra, z polami zamiast ikon.*

> **Stan:** dodatek przechodzi testy na atrapie klienta 3.3.5a, ale nie byl jeszcze sprawdzony w prawdziwym kliencie. Bledy zglaszaj w [Issues](https://github.com/stainleSSStar/BystanderAtlas/issues), najlepiej z trescia bledu Lua (`/console scriptErrors 1`).

Do gry kopiuje sie tylko wewnetrzny folder [BystanderAtlas](BystanderAtlas).

## Zmiany w 1.1.1

- Naprawione: po schowaniu interfejsu (Alt+Z, mapa na caly ekran) otwarte okno przestawalo samo przechodzic do instancji i do bossa w celu, a `/batlas tekst` zamykalo je zamiast szukac.

## Zmiany w 1.1.0

- Nowy wyglad okien: ciemna stal z czerwona krawedzia, wspolny dla wszystkich dodatkow Bystander. Dzialanie bez zmian.
- Nazwa na liscie AddOns jest czerwono-zlota.

## Testy

```
pip install lupa pillow numpy
python tests/run.py
python tools/preview.py
```

## Dane

`tools/build.py <folder>` sklada mapy, legendy i loot ze zrodel Atlasu i AtlasLoot 5.11.04 (czyta je jako tekst, niczego nie uruchamia). `tools/marks.json` to znaczniki odczytane z obrazkow tych map, dla ktorych zrodlo nie ma wspolrzednych (`tools/findmarks.py`).

## Licencja

GPL w wersji 2 lub nowszej ([LICENSE.txt](LICENSE.txt)), tak jak zrodla:

- [Atlas](https://github.com/AtlasMods): mapy i legendy. Dan Gilbert, Arith Hsu, Atlas Team; autorzy map sa podpisani na obrazkach.
- AtlasLoot 5.11.04: tabele lootu. Hegarol, Daviesh, Lag i zespol AtlasLoot.

## Motywy okien

W opcjach dodatku jest pozycja **Motyw**. Klikniecie przechodzi miedzy 49 motywami okien:
klasyczna stal z czerwienia, 25 neonowych (m.in. Cyjan, Roz, Limonka, Fiolet, Bursztyn, Lod,
Magneta, Szmaragd, Turkus, Lawenda, Slonce, Plomien) oraz 20 cyberowych (Matrix, Terminal,
Glitch, Hologram, VHS, Laser, Chrom, Neon Noir, Firewall, Darknet, Binarny, Arcade, Synteza,
Netrunner, Kwant, Wirus, Protokol, Implant, Nadzor, Piksel). Motyw zmienia tlo okien, ramki,
belke tytulowa, przyciski, pola wyboru i kolor prefiksu czatu; wybor zapisuje sie w ustawieniach.
