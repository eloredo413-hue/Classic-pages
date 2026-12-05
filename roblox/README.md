# Classic Hub (Roblox Studio project)

A Roblox experience whose whole screen is a phone-app style hub. In **Settings → Style** you pick a
**Site Version** (Early 2013, Late 2013, Early 2014, Late 2014, Mid 2015, Late 2015, Early 2016,
Mid 2016, Late 2016, Early 2017, Late 2017) and a **UI Shell**: Mobile (iOS), Mobile (Android) or Xbox.
The header, tabs, menus and page layouts change to match. Every game, player, group and item is real.

Its look is the hub's own period-style design, with its own name and logo, and Material Design icons
(Apache 2.0). It isn't a copy of Roblox's old apps.

## What works

| Page | What it does |
|---|---|
| Home | "Hello, name!", Recently Played (games you joined from the hub), Popular, My Feed cards, friends who are playing something (with **Join**) |
| Games | Sort, Genre and Version dropdowns; Featured, Popular, Top Rated, Most Visited, Up-and-Coming and Fun with Friends rows, each with See All. Games newer than your site version are hidden (a checkbox shows them) |
| Game page | Real icon, creator, **Play** (teleports you into the real game), favorites, likes and dislikes. Tabs: About (description, stats, game badges), Store (game passes with **Buy**), Leaderboards (most-won badges), Servers (join a server, or a friend in that game) |
| Avatar | 3D preview you can drag to turn. Your real inventory (after you allow it), or try items from the catalog. Body colours and skin tone. **Save to Roblox** opens Roblox's own confirmation prompt and saves the look to your real avatar. In 2013–2015 it uses the older "Character Customizer" layout with Wear and Remove buttons and colours for each body part |
| Catalog | Real catalog with categories and search. Item page with **Buy** (Roblox purchase prompt), **Try On**, **Favorite** |
| Friends | Your real friends with online and playing status and **Join**; follower and following counts; send friend requests to people in the server |
| Profile | Headshot, display name, status, friend, follower and following counts. Tabs: About (with full avatar), Creations (their games), Groups |
| Groups | Search all groups, your groups, group pages with ranks and **Join Group** (Roblox prompt) |
| More | Catalog, Profile, Friends or Avatar, Groups, Inventory, Rules, Promocodes, Settings, Builders Club |
| Inventory | Your items by category, with pages |
| Promocodes | Codes you define in `Config.lua` unlock titles (and optionally badges) in the hub |
| Builders Club | The historical Free, Classic, Turbo and Outrageous comparison, plus **Get Premium** (Roblox prompt) |
| Settings | Style (Site Version, UI Shell), Profile (status), Game (show newer games, reset avatar), Hub Music |
| Xbox shell | Tile dashboard with your avatar, search and big tiles; sub-pages open with a "B Back" bar |

Each player's settings, recently played games and status are saved (DataStore).

**Limits set by Roblox:** a game can't list another game's servers, show anyone's full follower list or
incoming friend requests, or read your Robux balance. Saving a look only keeps items you own. Hats and
clothes you try on but don't own show only inside the hub.

## Set it up (needs Roblox Studio on a computer)

1. Open **`ClassicHub.rbxlx`** in Roblox Studio.
2. **File → Publish to Roblox** (create a new experience).
3. **Home → Game Settings → Security**: turn on
   - **Allow HTTP Requests** (game lists, badges, profiles and group search come from Roblox's public web APIs)
   - **Enable Studio Access to API Services** (saving settings while testing in Studio)
   - **Allow Third Party Teleports** (so **Play** can send you into other games)
4. Press **Play** to test. Teleports and purchase prompts only fully work in the published game.

**Optional: Material icons.** Out of the box the hub uses emoji icons. For the proper icon set, upload
`assets/icons-sheet.png` once (Studio → **View → Asset Manager → Bulk Import**, or Creator Hub →
Development Items → Decals), copy its **image** asset id, and paste it into
`ReplicatedStorage › ClassicShared › Config` as `Config.IconSheet = <id>`.

**Other settings in `Config`:** the hub name, your own logo image, the starting site version and
shell, Hub Music tracks (audio ids you're allowed to use), promo codes, and badges to show on profiles.

## Files

```
ClassicHub.rbxlx              ready-to-open place (built from src/)
src/shared/Config.lua         your settings
src/shared/Theme.lua          site versions, shells, colours
src/shared/Icons.lua          icon sheet / emoji icons
src/server/Server.server.lua  web data, saving, teleports, avatar changes
src/client/init.client.lua    app shell: headers, tabs, side menu, navigation
src/client/UI.lua             UI building blocks
src/client/Pages/*.lua        Home and Games, Avatar and Catalog, Social, More and Settings and Xbox
assets/icons-sheet.png        Material Design icons (see LICENSE-material-icons.txt)
tools/build-place.js          rebuilds ClassicHub.rbxlx from src/ (node tools/build-place.js)
tools/make-icons.js           rebuilds the icon sheet
default.project.json          for Rojo users (rojo serve)
```
