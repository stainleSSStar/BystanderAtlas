"""Lista instancji: nazwa, dodatek (1-3), rodzaj, mapy i nazwy, pod ktorymi gra podaje strefe.

Mapa: "klucz w nowym Atlasie | klucz w starym Atlasie (NPC i loot) | nazwa zakladki".
"""
BRM = "CL_BlackrockMountainEnt|BlackrockSpireEnt|Wejscie"
HFC = "HellfireCitadelEnt|HCEnt|Wejscie"
CFR = "CL_CoilfangReservoirEnt|CoilfangReservoirEnt|Wejscie"
AUCH = "CL_AuchindounEnt|AuchindounEnt|Wejscie"
COT = "WL_CoTEnt|CoTEnt|Wejscie"
TK = "TempestKeepEnt||Wejscie"
ICE = "IcecrownEnt||Wejscie"
ULD = "UlduarEnt||Wejscie"

INSTANCES = [
    # Classic
    ("Ragefire Chasm", 1, "d", ["CL_RagefireChasm|RagefireChasm|Mapa"], []),
    ("Wailing Caverns", 1, "d", ["CL_WailingCaverns|WailingCaverns|Mapa", "CL_WailingCavernsEnt|WailingCavernsEnt|Wejscie"], []),
    ("The Deadmines", 1, "d", ["CL_TheDeadmines|TheDeadmines|Mapa", "CL_TheDeadminesEnt|TheDeadminesEnt|Wejscie"], ["Deadmines"]),
    ("Shadowfang Keep", 1, "d", ["CL_ShadowfangKeep|ShadowfangKeep|Mapa"], []),
    ("Blackfathom Deeps", 1, "d", ["CL_BlackfathomDeepsA|BlackfathomDeeps|Mapa A", "CL_BlackfathomDeepsB|BlackfathomDeeps|Mapa B", "CL_BlackfathomDeepsC|BlackfathomDeeps|Mapa C", "CL_BlackfathomDeepsEnt|BlackfathomDeepsEnt|Wejscie"], []),
    ("The Stockade", 1, "d", ["CL_TheStockade|TheStockade|Mapa"], ["Stormwind Stockade", "The Stockades"]),
    ("Gnomeregan", 1, "d", ["CL_Gnomeregan|Gnomeregan|Mapa", "CL_GnomereganEnt|GnomereganEnt|Wejscie"], []),
    ("Razorfen Kraul", 1, "d", ["CL_RazorfenKraul|RazorfenKraul|Mapa"], []),
    ("Scarlet Monastery", 1, "d", ["CL_SMGraveyard|SMGraveyard|Graveyard", "CL_SMLibrary|SMLibrary|Library", "CL_SMArmory|SMArmory|Armory", "CL_SMCathedral|SMCathedral|Cathedral", "CL_ScarletMonasteryEnt|SMEnt|Wejscie"], []),
    ("Razorfen Downs", 1, "d", ["CL_RazorfenDowns|RazorfenDowns|Mapa"], []),
    ("Uldaman", 1, "d", ["CL_Uldaman|Uldaman|Mapa", "CL_UldamanEnt|UldamanEnt|Wejscie"], []),
    ("Zul'Farrak", 1, "d", ["CL_ZulFarrak|ZulFarrak|Mapa"], []),
    ("Maraudon", 1, "d", ["CL_Maraudon|Maraudon|Mapa", "CL_MaraudonEnt|MaraudonEnt|Wejscie"], []),
    ("Sunken Temple", 1, "d", ["CL_TheSunkenTemple|TheSunkenTemple|Mapa", "CL_TheSunkenTempleEnt|TheSunkenTempleEnt|Wejscie"], ["The Temple of Atal'Hakkar", "Temple of Atal'Hakkar"]),
    ("Blackrock Depths", 1, "d", ["CL_BlackrockDepths|BlackrockDepths|Mapa", BRM], []),
    ("Lower Blackrock Spire", 1, "d", ["CL_BlackrockSpireLower|BlackrockSpireLower|Mapa", BRM], ["Blackrock Spire"]),
    ("Upper Blackrock Spire", 1, "d", ["CL_BlackrockSpireUpper|BlackrockSpireUpper|Mapa", BRM], []),
    ("Dire Maul", 1, "d", ["CL_DireMaulEast|DireMaulEast|East", "CL_DireMaulWest|DireMaulWest|West", "CL_DireMaulNorth|DireMaulNorth|North", "CL_DireMaulEnt|DireMaulEnt|Wejscie"], []),
    ("Scholomance", 1, "d", ["CL_Scholomance|Scholomance|Mapa"], []),
    ("Stratholme", 1, "d", ["CL_Stratholme|Stratholme|Mapa"], []),
    ("Zul'Gurub", 1, "r", ["CL_ZulGurub|ZulGurub|Mapa"], []),
    ("Ruins of Ahn'Qiraj", 1, "r", ["CL_TheRuinsofAhnQiraj|TheRuinsofAhnQiraj|Mapa"], []),
    ("Molten Core", 1, "r", ["CL_MoltenCore|MoltenCore|Mapa", BRM], ["The Molten Core"]),
    ("Blackwing Lair", 1, "r", ["CL_BlackwingLair|BlackwingLair|Mapa", BRM], []),
    ("Temple of Ahn'Qiraj", 1, "r", ["CL_TheTempleofAhnQiraj|TheTempleofAhnQiraj|Mapa"], ["Ahn'Qiraj", "Ahn'Qiraj Temple"]),
    # The Burning Crusade
    ("Hellfire Ramparts", 2, "d", ["CL_HCHellfireRamparts|HCHellfireRamparts|Mapa", HFC], ["Hellfire Citadel: Ramparts"]),
    ("The Blood Furnace", 2, "d", ["CL_HCBloodFurnace|HCBloodFurnace|Mapa", HFC], ["Hellfire Citadel: The Blood Furnace"]),
    ("The Slave Pens", 2, "d", ["CL_CFRTheSlavePens|CFRTheSlavePens|Mapa", CFR], ["Coilfang: The Slave Pens"]),
    ("The Underbog", 2, "d", ["CL_CFRTheUnderbog|CFRTheUnderbog|Mapa", CFR], ["Coilfang: The Underbog"]),
    ("Mana-Tombs", 2, "d", ["CL_AuchManaTombs|AuchManaTombs|Mapa", AUCH], ["Auchindoun: Mana-Tombs"]),
    ("Auchenai Crypts", 2, "d", ["CL_AuchAuchenaiCrypts|AuchAuchenaiCrypts|Mapa", AUCH], ["Auchindoun: Auchenai Crypts"]),
    ("Old Hillsbrad Foothills", 2, "d", ["CoTOldHillsbrad|CoTOldHillsbrad|Mapa", COT], ["The Escape From Durnholde", "The Escape from Durnholde"]),
    ("Sethekk Halls", 2, "d", ["CL_AuchSethekkHalls|AuchSethekkHalls|Mapa", AUCH], ["Auchindoun: Sethekk Halls"]),
    ("The Steamvault", 2, "d", ["CL_CFRTheSteamvault|CFRTheSteamvault|Mapa", CFR], ["Coilfang: The Steamvault"]),
    ("Shadow Labyrinth", 2, "d", ["CL_AuchShadowLabyrinth|AuchShadowLabyrinth|Mapa", AUCH], ["Auchindoun: Shadow Labyrinth"]),
    ("The Shattered Halls", 2, "d", ["CL_HCTheShatteredHalls|HCTheShatteredHalls|Mapa", HFC], ["Hellfire Citadel: The Shattered Halls"]),
    ("The Black Morass", 2, "d", ["CoTBlackMorass|CoTBlackMorass|Mapa", COT], ["Opening of the Dark Portal"]),
    ("The Mechanar", 2, "d", ["CL_TempestKeepMechanar|TempestKeepMechanar|Mapa", TK], ["Tempest Keep: The Mechanar"]),
    ("The Botanica", 2, "d", ["CL_TempestKeepBotanica|TempestKeepBotanica|Mapa", TK], ["Tempest Keep: The Botanica"]),
    ("The Arcatraz", 2, "d", ["CL_TempestKeepArcatraz|TempestKeepArcatraz|Mapa", TK], ["Tempest Keep: The Arcatraz"]),
    ("Magisters' Terrace", 2, "d", ["CL_MagistersTerrace|MagistersTerrace|Mapa"], ["Magister's Terrace"]),
    ("Karazhan", 2, "r", ["CL_KarazhanStart|KarazhanStart|Mapa A", "CL_KarazhanEnd|KarazhanEnd|Mapa B", "CL_KarazhanEnt|KarazhanEnt|Wejscie"], []),
    ("Gruul's Lair", 2, "r", ["CL_GruulsLair|GruulsLair|Mapa"], []),
    ("Magtheridon's Lair", 2, "r", ["CL_HCMagtheridonsLair|HCMagtheridonsLair|Mapa", HFC], []),
    ("Serpentshrine Cavern", 2, "r", ["CL_CFRSerpentshrineCavern|CFRSerpentshrineCavern|Mapa", CFR], ["Coilfang: Serpentshrine Cavern"]),
    ("Tempest Keep: The Eye", 2, "r", ["CL_TempestKeepTheEye|TempestKeepTheEye|Mapa", TK], ["Tempest Keep", "The Eye"]),
    ("Hyjal Summit", 2, "r", ["CoTHyjal|CoTHyjal|Mapa", COT], ["The Battle for Mount Hyjal", "Mount Hyjal"]),
    ("Black Temple", 2, "r", ["CL_BlackTempleStart|BlackTempleStart|Mapa A", "CL_BlackTempleBasement|BlackTempleBasement|Mapa B", "CL_BlackTempleTop|BlackTempleTop|Mapa C"], []),
    ("Zul'Aman", 2, "r", ["ZulAman|ZulAman|Mapa"], []),
    ("Sunwell Plateau", 2, "r", ["CL_SunwellPlateau|SunwellPlateau|Mapa"], ["The Sunwell"]),
    # Wrath of the Lich King
    ("Utgarde Keep", 3, "d", ["UtgardeKeep|UtgardeKeep|Mapa"], []),
    ("The Nexus", 3, "d", ["TheNexus|TheNexus|Mapa"], []),
    ("Azjol-Nerub", 3, "d", ["AzjolNerub|AzjolNerub|Mapa"], []),
    ("Ahn'kahet: The Old Kingdom", 3, "d", ["AhnKahet|AhnKahet|Mapa"], ["Ahn'kahet"]),
    ("Drak'Tharon Keep", 3, "d", ["DrakTharonKeep|DrakTharonKeep|Mapa"], []),
    ("The Violet Hold", 3, "d", ["VioletHold|VioletHold|Mapa"], ["Violet Hold"]),
    ("Gundrak", 3, "d", ["Gundrak|Gundrak|Mapa"], []),
    ("Halls of Stone", 3, "d", ["UlduarHallsofStone|UlduarHallsofStone|Mapa", ULD], ["Ulduar: Halls of Stone"]),
    ("Halls of Lightning", 3, "d", ["UlduarHallsofLightning|UlduarHallsofLightning|Mapa", ULD], ["Ulduar: Halls of Lightning"]),
    ("The Oculus", 3, "d", ["TheOculus|TheOculus|Mapa"], []),
    ("The Culling of Stratholme", 3, "d", ["CoTOldStratholme|CoTOldStratholme|Mapa", COT], ["Culling of Stratholme"]),
    ("Utgarde Pinnacle", 3, "d", ["UtgardePinnacle|UtgardePinnacle|Mapa"], []),
    ("Trial of the Champion", 3, "d", ["TrialOfTheChampion|TrialOfTheChampion|Mapa"], []),
    ("The Forge of Souls", 3, "d", ["FHTheForgeOfSouls|FHTheForgeOfSouls|Mapa", ICE], []),
    ("Pit of Saron", 3, "d", ["FHPitOfSaron|FHPitOfSaron|Mapa", ICE], []),
    ("Halls of Reflection", 3, "d", ["FHHallsOfReflection|FHHallsOfReflection|Mapa", ICE], []),
    ("Naxxramas", 3, "r", ["Naxxramas|Naxxramas|Mapa"], []),
    ("The Obsidian Sanctum", 3, "r", ["ObsidianSanctum|ObsidianSanctum|Mapa"], []),
    ("The Eye of Eternity", 3, "r", ["TheEyeOfEternity|TheEyeOfEternity|Mapa"], []),
    ("Vault of Archavon", 3, "r", ["VaultOfArchavon|VaultOfArchavon|Mapa"], []),
    ("Ulduar", 3, "r", ["UlduarA|UlduarA|Mapa A", "UlduarB|UlduarB|Mapa B", "UlduarC|UlduarC|Mapa C", "UlduarD|UlduarD|Mapa D", "UlduarE|UlduarE|Mapa E", ULD], []),
    ("Trial of the Crusader", 3, "r", ["TrialOfTheCrusader|TrialOfTheCrusader|Mapa"], []),
    ("Onyxia's Lair", 3, "r", ["CL_OnyxiasLair|OnyxiasLair|Mapa"], []),
    ("Icecrown Citadel", 3, "r", ["IcecrownCitadelA|IcecrownCitadelA|Mapa A", "IcecrownCitadelB|IcecrownCitadelB|Mapa B", "IcecrownCitadelC|IcecrownCitadelC|Mapa C", ICE], []),
    ("The Ruby Sanctum", 3, "r", ["RubySanctum|RubySanctum|Mapa"], []),
]
