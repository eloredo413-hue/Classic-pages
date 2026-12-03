# Brickverse: Classic Pages

A mobile-first game-portal "time machine". Tap the **⏱ year** button to switch the whole
site between nine eras (2006, 2008, 2010, 2012, 2014, 2016, 2018, 2021, 2024). Each era has
its own look, in the general web design fashion of that year: early-web boxes, glossy Web 2.0,
flat design, dark mode and soft modern. Each era also has its own navigation (top links, side drawer or
bottom tab bar), home page layout and features. Games and members that didn't exist yet in a
year are hidden.

Brickverse is an original project. Its name, logo, games, characters and art are all made up and drawn
in code. It is not affiliated with any real platform.

## What works

- **Live world simulation**: about 400 simulated members come online, go offline, and join, leave or
  hop between game servers every couple of seconds. Player counts, presence dots and feeds update live.
- **Game pages** with a live **server list**: players in each server, fullness, ping, friends in a
  server, and a **Join** button for that exact server.
- **Joining a game**: a loading screen, then a playable top-down place. You get a touch joystick, a
  jump button, chat with bubbles, and NPCs that wander, talk and answer you. People **join and leave
  your server in real time**, and the player list lets you add them as friends.
- **Friends**: presence (online, or which game they're in), **Join friend** to follow them into
  their server, friend requests, and pop-up alerts like "X joined Y [Join]".
- **People search**, profiles and creations.
- **Catalog / Marketplace** with currency (Tokens, plus Tickets in the early eras), a daily bonus, and
  Tokens earned while playing.
- **Avatar editor**: body colours, hats and clothes you own.
- Settings: username, status, era, reset. Everything is saved on the device.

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
www/js/play.js            in-game client (canvas, joystick, chat)
www/css/base.css          shared mobile layout
www/css/eras.css          one theme per era
www/sw.js, manifest       PWA / offline
capacitor.config.json     Android wrapper config
```
