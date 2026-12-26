# Star Wars Battlefront II (2017) Galactic Conquest 1.1.0

![alt text](https://github.com/tezla55/galactic-conquest/blob/main/images/SWBF2_GC_Logo.png "Galactic Conquest Logo")

## A strategic campaign layer for STAR WARS Battlefront II (2017)

Play using the .exe file in [Releases](https://github.com/tezla55/galactic-conquest/releases/tag/1.1) or [play the offline version in your browser.](https://tezla55.github.io/galactic-conquest/)

## What's New in 1.1?
- **Capital Ship Boarding**: Board and defend fleets when playing Supremacy in your campaign. The winner of the ground battle wins the planet, but the fleet escapes to their home world if the capital ship attack fails.
- **Multiplayer Updates**: GALACTIC CONQUEST now uses a relay server to facilitate online matches, so setup is now simpler and more reliable. Any user should now be able to connect to any host.
- **Hosting Servers**: You can now host and launch a server directly from GALACTIC CONQUEST instead of having to launch in manually from Kyber.
- **Spectator Mode**: Users wanting to watch another user's campaign can use the "WATCH A GAME" feature. This is intended for players who are participating in a campaign but not commanding fleets.
- **Play in a Browser**: The entire GALACTIC CONQUEST client now runs in a browser! You can play offline matches this way (it gives you the match settings to play in Instant Action), join online campaigns, and spectate from this mode. Full .exe version is recommended for Kyber functionality.
- **Offline Cross-Era Campaigns**: Offline mode now has a "Galactic War" map option, where your campaign uses every planet in the game in a galaxy wide galactic conquest campaign. Battles can be fought in cross-era using the Instant Action Overhaul V2 mod, allowing for longer, more expansive campaigns.
- **UI Updates and Quality of Life**: UI and elements have been overhauled, making the interface more readable. Slight balance adjustments have also been made to improve campaigns and matches.

Taking inspiration from the original STAR WARS Battlefront II (2005), this mod implements a full-on strategy game mode outside of matches where you take control of a faction, build your fleets, and fight for control of planets. When you or the enemy faction come into contact with each other, battles are fought and resolved in real Battlefront II matches played and controlled through [KYBER](https://kyber.gg) or set up by hand in Offline mode using an [Instant Action](https://www.nexusmods.com/starwarsbattlefront22017/mods/13320) mod.

![alt text](https://github.com/tezla55/galactic-conquest/blob/main/images/GC_Map_Screenshot.png "Galactic Conquest Screenshot")

There are three campaigns: **Clone Wars**, **Galactic Civil War**, and the **Sequel Era**. Play against an AI opponent or online with friends.

In Single-Player mode, the enemy faction is controlled by the AI, and all battles are fought against bots. A mod to improve multiplayer bot needed, otherwise bots will not fight correctly or use special units and heroes. Galactic Conquest was made with [Battlefront+](https://www.nexusmods.com/starwarsbattlefront22017/mods/7592) in mind (which does this), but it also works with [Instant Online Improvements](https://www.nexusmods.com/starwarsbattlefront22017/mods/3658) if you prefer a more vanilla experience. 

The Galactic Conquest program was built from the ground up in Godot and is packaged as a standalone .exe. It also has controller support built in, but you will need to switch windows using a keyboard and mouse.

![alt text](https://github.com/tezla55/galactic-conquest/blob/main/images/Tatooine_Battle_Screenshot.png "Tatooine Battle Screenshot")

# An Automated Galactic Conquest Campaign
KYBER is recommended for full functionality. Galactic Conquest uses a KYBER plugin to switch maps, set modes, adjust bot counts, set bot difficulty, and read match results directly to your campaign. There are a few limitations to this implementation which are detailed below.

# Installation
- Download and install [KYBER](https://kyber.gg) (unless you want to set up matches manually using [Instant Action](https://www.nexusmods.com/starwarsbattlefront22017/mods/13320)).
- In KYBER, proceed to set up and and download either [Battlefront+](https://www.nexusmods.com/starwarsbattlefront22017/mods/7592) or [Instant Online Improvements](https://www.nexusmods.com/starwarsbattlefront22017/mods/3658) for bot support.
- Download the latest .exe from [releases](https://github.com/tezla55/galactic-conquest/releases) and run it.
- Launch the .exe file. While setting up a campaign, it will launch KYBER with a custom plugin.
- Host a server in KYBER with the mods you want.

## 1.1 Gameplay Trailer

[<img src="https://img.youtube.com/vi/wTeViDPpzmM/maxresdefault.jpg" width="1280" height="720"
/>](https://www.youtube.com/watch?v=wTeViDPpzmM)

# Limitations
- Starfighter Assault is not supported. Mods do not improve the AI behavior on these matches, so they were purposefully left out. You can enable them for online campaigns by clicking the "MORE" button when setting up a game. 10v10 is recommended.
- Space battle co-op matches are only available in the Clone Wars and Sequel Era campaigns, as those were the only eras DICE developed capitol ship maps for. For Galactic Civil War space battles, a match of Blast on the nearest planet will be fought instead.
- Online multiplayer will do its best to put players on correct teams, but it may not be perfect. You may need to adjust players/teams through KYBER.
- In online multiplayer matches on co-op, players should be switched to the appropriate team. However, objective messages and on-screen text may appear incorrect since they are defending on an "Attack" Co-op match or attacking on a "Defense" Co-op match.
- Probably some bugs and crashes. Sometimes KYBER may not load your server with mods and you will need to reset it, etc. etc.

If the program isn't able to determine a match result for whatever reason, you can enable the "Show the More... KYBER debug menu" option in the settings. This will give you the ability to manually select who won a match or restart the match.

## Enjoyed the mod?
Feel free to [buy me a coffee :)](https://buymeacoffee.com/drtezla)

# AI Disclaimer
This mod was made with the assistance of Claude. That being said, every build was tested by a real human being with hands on a controller/keyboard. Game balance was adjusted manually by a human and every feature was implemented with a human in the loop reviewing, testing, and pushing back. Textures, models, and other elements were made by real human beings as well (see credits below).

# Credits

**Models**
- Starkiller Base — [GrizzleSyrens](https://sketchfab.com/grizzlesyrens)
- Imperial-class Star Destroyer — [Heataker](https://sketchfab.com/Heataker)
- Mon Calamari cruiser — [StarWars-Universe](https://sketchfab.com/SWU)
- Republic Venator-class Star Destroyer — [Commander Cody](https://sketchfab.com/CaptainMiguel)
- Death Star II — [N8](https://sketchfab.com/nathanmlange)
- First Order Resurgent-class Star Destroyer — [dmitrtihom](https://sketchfab.com/dmitrtihom)
- Resistance Raddus MC85 Star Cruiser — [dmitrtihom](https://sketchfab.com/dmitrtihom)
- Imperial Venator-class Star Destroyer — [dmitrtihom](https://sketchfab.com/dmitrtihom)

**Planet and sky textures**
- Hoth, Endor, Felucia, Geonosis, and Kashyyyk — [Darth Vader666](https://www.moddb.com/members/darthvader666)
- Scarif — [northlogic](https://sketchfab.com/northlogicvfx) (*Dark Water Planet — 8K Textures*)
- Tatooine and Jakku — [Rob Tuytel / Poly Haven](https://polyhaven.com/a/aerial_beach_02) (*aerial_beach_02*, CC0)
- Naboo — [Shiny Man](https://shinyman.artstation.com) (*Exotic Planet 01*)
- Takodana — [Shiny Man](https://shinyman.artstation.com) (*Terran Planet 09*)
- Bespin, Yavin 4, and Kessel — [Screaming Brain Studios](https://screamingbrainstudios.com/) (*Planet Texture Pack*, CC0)
- Kamino and the starfield backdrop — [Solar System Scope](https://www.solarsystemscope.com/textures/) (CC BY 4.0)
- Milky Way galaxy texture — NASA/JPL-Caltech/R. Hurt (SSC), public domain

**Development, QA, and fixes**
- in-app custom/VPN IP join code/direct IP join option (used as backup if relay is down): Mroxny


> **Code only repository.** Bulk planet art (`ui/art/`), 3D models (`3D/`), UI star photos
> (`ui/Stars/`), sounds not tracked here since they are made by other people. Packaged builds
> are attached to GitHub Releases.

*Galactic Conquest is an unofficial, non-commercial fan project. It is not affiliated with, endorsed by, or sponsored by Lucasfilm, Disney, Electronic Arts, DICE, or KYBER. STAR WARS and related names are trademarks of their respective owners.*
