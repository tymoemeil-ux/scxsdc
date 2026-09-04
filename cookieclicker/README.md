# 🍪 Cookie Clicker Tycoon — BUT it's Roblox

A Cookie Clicker–style game with full **Roblox** flavor: blocky avatars, a faux Roblox
top bar, studded baseplate background, chunky UI, and a powerful **admin panel** loaded
with events, announcements, lucks, boosts, (fake) multiplayer tools, brainrot commands,
and **10,000,000,000 admin options**.

## Run it

```bash
cd cookieclicker
python3 -m http.server 8080
# open http://localhost:8080
```

(Any static file server works — it's plain HTML/CSS/JS, no build step.)

## Admin panel

Click the ⚙️ gear in the top-right (or press it), enter the password:

```
11111
```

### What's inside (7 tabs)

| Tab | Contents |
|---|---|
| 💻 **Console** | Type commands directly: `help`, `give cookies 1000000`, `addmultiplayer 10`, `steal`, `skibidi`, `announce ...`, `ban <name>`, `luck 90`, `boost cps 10`, `freebobux`, `nuke`, ... (you can also type `/command` in the chat box) |
| ⚡ **Events** | Frenzy x7, Cookie Rain, Golden Cookie, Grandmapocalypse, Lucky Day, Click Storm, Server Nuke, Free Bobux, Ohio Chaos, Server Party |
| 📢 **Announcements** | Broadcast Roblox-style banner announcements to the whole server (custom text + 10 meme templates) |
| 🍀 **Luck & Boosts** | Golden-cookie luck slider, click multiplier, production multiplier, game-speed, frenzy/click-storm toggles |
| 👥 **Multiplayer** | `addmultiplayer`, kick/ban/give-admin/steal per player, kick-all, random ban, chat-spam toggle — fake players join, chat brainrot, and earn cookies in real time |
| 🧠 **Brainrot** | skibidi, sigma, rizz, gyatt, fanum tax, mewing, tralala shark, ohio, **steal** (steal a player's cookies), and BRAINROT MAX (everything at once) |
| 🔢 **10B Options** | A virtualized list of **10,000,000,000** procedurally-generated admin options. Every one actually works. Search for anything (`skibidi`, `ban`, `cookies`...) and activate options forever. You'll never reach the end. |

## Gameplay

- Click the giant Roblox-style cookie (or press **Space**) to bake.
- Buy 12 buildings: Noob Cursor → Bacon Hair → Cookie Grandma → ... → 1x1x1x1 Mainframe → Skibidi Toilet → Sigma Grindset HQ.
- Buy 9 upgrades for click power / production multipliers.
- Golden (and 🚽 skibidi) cookies spawn randomly — click them for frenzies, cookie bursts, or Bobux.
- Progress auto-saves to `localStorage`.
