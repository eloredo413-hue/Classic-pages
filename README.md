> **New: [`roblox/`](roblox/README.md) — Classic Hub**, a Roblox Studio project with 2013–2017 phone-app
> style pages, real games and a working avatar editor. The Brickverse web app below is the older project.

# Brickverse: Classic Pages

A game-portal "time machine" for phones. Tap the **⏱ year** button to switch between ten eras:

- **2006, 2008, 2010, 2012: desktop websites.** Fixed-width pages (900px) with a header, link bar,
  sidebars and multi-column boxes, shrunk to fit the phone like an old site in a mobile browser.
  Pinch to zoom.
- **2013, 2014, 2016, 2018, 2021, 2024: phone apps.** An app bar with page titles and back buttons,
  and a side drawer (2013–2016) or bottom tab bar (2018+). They also have square game icons, a sticky
  Play button and a launch splash screen. Each year follows the app design style of its time:
  Holo-style dark bars, early flat Material, a white bar with bottom tabs, dark mode, and soft modern.

All looks, colours, icons and the logo are original. The bundled fonts (Source Sans 3, Montserrat,
Inter) are under the SIL Open Font License; see `www/fonts/`.

## Two modes

**Live (default): real Roblox data** from Roblox's public web APIs. It's read-only and needs no login.
- Real games with their real thumbnails, live player counts (refreshed every 30 s), likes, visits and
  descriptions, drawn from Roblox's own Top Playing / Trending / Up-and-Coming / Fun with Friends lists.
- The year button filters by each game's **real creation date**, so 2010 shows only games that existed in 2010.
- **Servers tab**: real public servers with player counts, ping and FPS. **Join** / **Play** open
  that exact server in the Roblox app (`roblox.com/games/start?placeId=…&gameInstanceId=…`).
- **People**: search any real player, see their avatar, followers and what they're wearing, and
  **follow** them. The app checks followed players' status every 20 s. When one joins a game you get a
  pop-up and a feed entry, with **Join** if they share their game (Roblox privacy settings decide that).
- **Catalog**: real items with images, prices and creators, limited to items released by the
  selected year. Buying happens on Roblox.
- **Avatar**: type your Roblox username (no password) to show your real avatar and the items you're wearing.

Limits of the public APIs: Roblox no longer shares who is inside each server, and friend lists need
a login, so the app uses "following" instead. Player counts are today's numbers, not historical ones.

In the **Android app**, requests go straight to roblox.com through Capacitor's native HTTP. In a
**web browser**, they go through `roproxy.com`, a community mirror that adds the CORS headers browsers
need. That mirror blocks server lists, so server lists only appear in the app.

**Offline demo**: a fully simulated world (made-up games and members, players joining and
leaving servers, friends, a playable demo place, and a catalog with play currency). Switch modes in
Settings.

Brickverse is an unofficial fan project and is not affiliated with Roblox. It uses its own name,
logo and page design. Game, avatar and item images are loaded live from Roblox and are not bundled
in the app.

## Features in Demo mode

## Run it

```bash
npm run serve        # then open http://localhost:8080 on your phone/desktop
```
It's plain HTML/CSS/JS in `www/`, so there's no build step.

## Running it as an Android app

**Option 1: Real APK (recommended).** The app is wrapped with [Capacitor](https://capacitorjs.com).
- **No computer needed:** every push runs the GitHub Actions workflow
  `.github/workflows/android.yml`. Open the run under the repo's **Actions** tab, download
  `brickverse-debug-apk`, unzip it and open `app-debug.apk` on your phone. Android will ask you to
  allow installing from that source.
- **Locally** (needs JDK 21 + Android SDK, or Android Studio):
  ```bash
  npm install
  npm run android:init    # first time only: creates android/ and the app icons
  npm run android:build   # APK at android/app/build/outputs/apk/debug/app-debug.apk
  npm run android:open    # or open in Android Studio to run on a device/emulator
  ```

**Option 2: Install as a PWA.** Host `www/` on any HTTPS site, such as GitHub Pages. Then open it in
Chrome on Android and choose ⋮ → **Install app**. It runs full-screen with its own icon and works
offline. Settings → "Install Brickverse" also triggers the install prompt.

**Publishing to Google Play** needs a signed release build
(`./gradlew bundleRelease` with your own keystore) and a Play Console account.

## Layout

```
www/index.html            app shell
www/js/data.js            eras, games, members, catalog (seeded and procedural)
www/js/sim.js             live presence and server simulation
www/js/art.js             procedural SVG avatars and thumbnails
www/js/app.js             router, era-specific pages, actions
www/js/play.js            demo in-game client (canvas, joystick, chat)
www/js/live.js            Roblox public API client
www/js/liveviews.js       Live-mode pages, following + presence polling
www/css/base.css          shared mobile layout
www/css/eras.css          one theme per era
www/sw.js, manifest       PWA / offline
capacitor.config.json     Android wrapper config
```
