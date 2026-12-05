# Classic Hub (Roblox Studio project)

A Roblox experience whose whole screen is an Android phone-app style hub. In **Settings → Style** you pick a
**Site Version** (Early 2013, Late 2013, Early 2014, Late 2014, Mid 2015, Late 2015, Early 2016,
Mid 2016, Late 2016, Early 2017, Late 2017). The header colours, tabs and page layouts change to match;
2015 colours each section (blue Home, green Games, orange Character, light blue Friends, black More).
Every game, player, group and item is real.

Its look is the hub's own period-style design, with its own name and logo, and Material Design icons
(Apache 2.0) drawn in-game from shapes (`IconShapes.lua`), so no image upload is needed. It isn't a copy of
Roblox's old apps.

## What works

| Page | What it does |
|---|---|
| Home | "Hello, name!", Recently Played (games you joined from the hub), Popular, My Feed cards, friends who are playing something (with **Join**) |
| Games | Hundreds of real games: every list on Roblox's explore pages plus searches that also find older games. Sort (Popular, Featured, Top Rated, Most Visited, Top Earning, Up-and-Coming, Fun with Friends, Top Revisited, Release Date newest/oldest, A-Z), Genre and Version filters, **Load More**. Search covers all of Roblox. Games newer than your site version are hidden (a checkbox shows them) |
| Game page | Real icon, creator, **Play** (teleports you into the real game), favorites, likes and dislikes. Tabs: About (description, stats, game badges), Store (game passes with **Buy**), Leaderboards (most-won badges), Servers (join a server, or a friend in that game) |
| Avatar | 3D preview you can drag to turn. Your real inventory (after you allow it), or try items from the catalog. Body colours and skin tone. **Save to Roblox** opens Roblox's own confirmation prompt and saves the look to your real avatar. In 2013–2015 it uses the older "Character Customizer" layout with Wear and Remove buttons and colours for each body part |
| Catalog | Real catalog: 17 categories (incl. Gear and Packages), 7 sort orders, search, **Load More**. Item page with **Buy** (Roblox purchase prompt), **Try On**, **Favorite** |
| Friends | Your real friends with online and playing status and **Join**; follower and following counts; send friend requests to people in the server |
| Profile | Headshot, display name, status, friend, follower and following counts. Tabs: About (with full avatar), Creations (their games), Groups |
| Groups | Search all groups, your groups, group pages with ranks and **Join Group** (Roblox prompt) |
| More | Catalog, Profile, Friends or Avatar, Groups, Inventory, Rules, Promocodes, Settings, Builders Club |
| Inventory | Your items by category, with pages |
| Promocodes | Codes you define in `Config.lua` unlock titles (and optionally badges) in the hub |
| Builders Club | The historical Free, Classic, Turbo and Outrageous comparison, plus **Get Premium** (Roblox prompt) |
| Settings | Style (Site Version, Bottom Buttons position for phones whose own buttons cover the tabs), Profile (status), Game (show newer games, reset avatar), Hub Music |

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

**Optional: sharper icons.** The hub draws its icons from shapes. For image-quality icons, upload
`assets/icons-sheet.png` once (Studio → **View → Asset Manager → Bulk Import**, or Creator Hub →
Development Items → Decals), copy its **image** asset id, and paste it into
`ReplicatedStorage › ClassicShared › Config` as `Config.IconSheet = <id>`.

**Other settings in `Config`:** the hub name, your own logo image, the starting site version and
shell, Hub Music tracks (audio ids you're allowed to use), promo codes, and badges to show on profiles.

## Files

```
ClassicHub.rbxl / .rbxlx      ready-to-open place (built from src/); upload the .rbxl with Open Cloud
src/shared/Config.lua         your settings
src/shared/Theme.lua          site versions, shells, colours
src/shared/Icons.lua          icons (built-in shapes, or an uploaded sheet)
src/shared/IconShapes.lua     Material icons as rectangles (tools/make-icon-shapes.js)
src/server/Server.server.lua  web data, saving, teleports, avatar changes
src/client/init.client.lua    app shell: headers, tabs, side menu, navigation
src/client/UI.lua             UI building blocks
src/client/Pages/*.lua        Home and Games, Avatar and Catalog, Social, More and Settings
assets/icons-sheet.png        Material Design icons (see LICENSE-material-icons.txt)
tools/build-place.js          rebuilds ClassicHub.rbxlx from src/ (node tools/build-place.js)
tools/make-icons.js           rebuilds the icon sheet
default.project.json          for Rojo users (rojo serve)
```
