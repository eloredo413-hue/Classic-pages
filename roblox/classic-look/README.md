# Classic Look (2013–2014)

Two scripts that make any place look and play like Roblox did around 2013–2014. Everything is drawn by
the scripts themselves; no Roblox images or sounds are used.

| File | Put it in | What it does |
|---|---|---|
| `ClassicLook.server.lua` | ServerScriptService (Script) | **Lighting:** brightness 1, black ambient, grey outdoor ambient, 2 pm sun, no fog, and no bloom, sun rays, colour grading, atmosphere, clouds or animated grass. **Physics:** walk speed 16, jump power 50, steep slopes climbable, no auto-jump, characters fall apart on death. **Bricks:** studs on top and inlets underneath plastic blocks. **Names:** usernames and health bars over heads |
| `ClassicLook.client.lua` | StarterPlayer › StarterPlayerScripts (LocalScript) | Grey **Menu** bar (Reset Character, Leave Game, Resume), a green-to-red **health bar** top right, a **leaderboard** that shows `leaderstats` (tap the header to fold it), classic camera (zoom to 400, field of view 70), thumbstick controls on phones, Arial chat in a grey box, no emotes menu |

Each script has a `Settings` table at the top to turn parts on or off.

`ClassicLook.rbxl` is a small test map with both scripts already in place (`node tools/build-place.js look`).

**Limits set by Roblox:**
- Games can't change the lighting engine itself (Compatibility), the old part materials or the old
  physics solver from a script. Those are Studio-only settings.
- Roblox's own top-left buttons and the chat window's layout can't be removed or redrawn. The scripts
  restyle what's allowed.
- For blocky R6 characters like 2013, set **Avatar type: R6** on Creator Hub → your experience →
  **Avatar** (it works from a phone browser).
