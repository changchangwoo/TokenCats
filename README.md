<p align="center">
  <img src="app/TokenCats/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" alt="TokenCats">
</p>

<h1 align="center">TokenCats</h1>

<p align="center">
  <a href="https://github.com/changchangwoo/TokenCats/actions/workflows/ci.yml"><img src="https://github.com/changchangwoo/TokenCats/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/macOS-14+-2F6FDE?logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white" alt="Swift 6">
  <img src="https://img.shields.io/badge/Apple%20Silicon%20%C2%B7%20Intel-universal-555555" alt="Apple Silicon · Intel">
  <img src="https://img.shields.io/badge/Claude%20Code%20%C2%B7%20Codex-supported-D97757" alt="Claude Code · Codex">
  <img src="https://img.shields.io/badge/license-GPL--3.0-4CAF50" alt="license GPL-3.0">
</p>

<p align="center">
  <b>English</b> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.ja.md">日本語</a>
</p>

<p align="center">
  <b>Raise cats with your AI agent tokens, and show them off on your GitHub profile.</b><br>
  Tokens you spend in Claude Code and Codex become churu, and the cats you adopt with churu live in a room inside your MacBook notch.
</p>

<p align="center">
  <a href="docs/readme/hero.mp4"><img src="docs/readme/hero.gif" width="840" alt="A black cat greets you, the notch opens, and the room becomes a GitHub profile card."></a>
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#customize-your-github-profile">Customize your GitHub profile</a> · <a href="docs/readme/hero.mp4">Watch the 17-second demo · MP4</a>
</p>

<hr>

> TokenCats currently reads tokens from **Claude Code** and **Codex**.<br>
> Going forward, we plan to support more agents such as Gemini CLI and Kiro. Contributors are always welcome!

<p align="center">
  <a href="docs/readme/notch.mp4"><img src="docs/readme/notch.gif" width="636" alt="In a moonlit bamboo forest, a black cat blinks slowly, a Siamese watches a Dragon Li walk by, and a Norwegian cat nods off."></a>
</p>

- With the notch closed, the cats sit on either side of it.
- Hover the notch and the room opens. The cats walk around, groom themselves, and float a heart when you pet them.
- Pet a cat or give it churu and its bond level climbs toward 99. You can give each cat its own name, too.
- Below the room you can see your churu, today's tokens, your Claude and Codex usage limits, and whether each service is up.

### A cat on your desktop

Right-click a cat and choose **Take to desktop**. It sits beside your work and keeps an eye on your agents for you.

<p align="center">
  <a href="docs/readme/desktop.mp4"><img src="docs/readme/desktop.gif" width="840" alt="A black cat announces a finished task. Click the session to return to its terminal."></a>
</p>

- 💬 It tells you when an agent finishes, fails, or is waiting for you.
- 🚨 It speaks up when a usage limit passes 70% and 90%.
- 👆 Click the cat to see today’s sessions, then click a session to jump to its terminal. Press and hold the cat to pet it.
- 🖐️ Drag it anywhere. Right-click to resize it or send it back to the notch.

<details>
<summary>Which terminals can it jump to?</summary>

Orca, Terminal.app, iTerm2, WezTerm and cmux, including tmux panes. Terminal.app and iTerm2 may ask for Automation permission, and cmux needs `CMUX_SOCKET_MODE=allowAll`. Only Orca has been checked end to end so far. Chats in the Codex desktop app are not included.
</details>

### Grow closer over time

Pause the pointer near your cat. At first, it follows with its eyes. As your bond grows, it leans in and gives you a slow blink. From Lv.81, a little heart sometimes floats up as your cat blinks.

<p align="center">
  <a href="docs/readme/bond.mp4"><img src="docs/readme/bond.gif" width="720" alt="The same black cat reacts to the pointer at bond levels 1 and 99."></a>
</p>

### How it works

<table>
<tr>
<td width="50%"><img src="docs/readme/store.png" width="100%" alt="The store, selling adoption boxes and room backgrounds"></td>
<td>

1. 🪙 **Code.** TokenCats counts the tokens you spend in Claude Code and Codex.
2. 🐟 **Churu piles up.** One token is one churu, and three small daily missions add a bonus.
3. 📦 **Adopt.** An adoption box costs 10 million churu.
4. 🏠 **Decorate.** Buy backgrounds and props for the room.
5. 🖼️ **Show off.** Your room becomes your GitHub profile card.

</td>
</tr>
</table>

<details>
<summary>How exactly is churu counted?</summary>

- Three kinds of tokens count as churu: uncached input, cache writes, and output.
- Tokens read back from the cache don't count. Counting every re-read of the same content would inflate the number far too much.
- Each past day's total is frozen once the day ends, so churu you've already earned never shrinks even if log files are deleted.
</details>

### Your usage at a glance

<table>
<tr>
<td width="50%"><img src="docs/readme/stats.png" width="100%" alt="Stats screen with a year of contribution squares, tokens per weekday for the last 7 days, and the Claude/Codex split"></td>
<td>

- **A year of squares:** each day's tokens are painted like a GitHub contribution graph. Heavy days get a paw stamp.
- **365-day total, daily average, and usage streak** at a glance.
- **Last 7 days:** tokens per weekday, the Claude/Codex split, and estimated cost at API prices.

</td>
</tr>
</table>

### Make the room yours

<table>
<tr>
<td width="50%"><img src="docs/readme/collection.png" width="100%" alt="The collection, where you pick a background and the cats that live in the room"></td>
<td>

Choose from nine backgrounds and props, and pick what goes on your card (token counts, the year of squares).
- Tap a background in the collection and the room changes right away.
- Four cats live in the room; the rest wait in the collection.

</td>
</tr>
</table>

### Customize your GitHub profile

Put your cat room and a year of token usage on your GitHub profile.

<p align="center">
  <a href="docs/readme/profile.mp4"><img src="docs/readme/profile.gif" width="840" alt="Four cats and the same activity graph against five backgrounds, from a cozy room to a moonlit bamboo forest"></a><br>
  <sub>Five examples are shown here. Your profile uses the background you choose.</sub>
</p>

During setup, select **Connect with GitHub** → **Add to README**.

No server is needed. TokenCats saves one SVG on the `catroom` branch of your profile repository and updates only the marked section of your README.

<details>
<summary>New to profile repositories?</summary>

Create a public repository on GitHub named after your username (for example `changchangwoo/changchangwoo`), and its README shows up at the top of your profile. If you don't have one yet, the app gives you a link that creates it.
</details>

<details>
<summary>Want to add it by hand?</summary>

The app inserts the block below into your README. You can paste the same thing yourself (replace `username`).

```md
<!-- tokencats:start -->
<a href="https://github.com/changchangwoo/TokenCats"><img src="https://raw.githubusercontent.com/username/username/catroom/catroom.svg" width="100%" alt="My cat room and agent activity"></a>
<!-- tokencats:end -->
```
</details>

### Cute cats waiting for you!

Open an adoption box and a cat comes out, depending on its rarity.
Look for **Dragon Li** in the Rare tier and **Panda Cat** in the Unique tier.

| Rarity | Odds | Cats |
|---|---|---|
| Common | 50% | <img src="docs/readme/cat-black.png" width="64" alt="Black"> <img src="docs/readme/cat-cheese.png" width="64" alt="Cheese"> <img src="docs/readme/cat-split.png" width="64" alt="Calico"> <img src="docs/readme/cat-tabby.png" width="64" alt="Tabby"> |
| Uncommon | 30% | <img src="docs/readme/cat-white.png" width="64" alt="White"> <img src="docs/readme/cat-tuxedo.png" width="64" alt="Tuxedo"> <img src="docs/readme/cat-cream.png" width="64" alt="Cream"> |
| Rare | 15% | <img src="docs/readme/cat-siamese.png" width="64" alt="Siamese"> <img src="docs/readme/cat-sphynx.png" width="64" alt="Sphynx"> <img src="docs/readme/cat-dragon-li.png" width="64" alt="Dragon Li"> |
| Unique | 5% | <img src="docs/readme/cat-foxfire.png" width="64" alt="Foxfire"> <img src="docs/readme/cat-norwegian.png" width="64" alt="Norwegian"> <img src="docs/readme/cat-panda.png" width="64" alt="Panda Cat"> |

### Install

```sh
brew install --cask changchangwoo/tap/tokencats
```

- Runs on macOS 14 or later. On a Mac without a notch, it sits at menu bar height.
- The app updates itself: once a day it looks for a new version and asks before installing. You can also run `brew upgrade --cask tokencats`.

<details>
<summary>If it won't install or open</summary>

- Type the full name as shown above. Homebrew refuses to install the short `tokencats` on its own.
- The app is ad-hoc signed and not notarized. The Homebrew cask removes macOS quarantine from `TokenCats.app` so it can open.
- If you download the zip from [Releases](https://github.com/changchangwoo/TokenCats/releases) instead, macOS will say the app cannot be opened the first time. Open System Settings › Privacy & Security, scroll down and click **Open Anyway**, or run `xattr -dr com.apple.quarantine /Applications/TokenCats.app` in Terminal.
</details>

<details>
<summary><b>Privacy</b> — what it reads, writes, and sends</summary>
<br>

| | |
|---|---|
| **Reads** | Usage logs under `~/.claude` and `~/.codex`. Only token counts and model names are counted. Prompt contents are never stored or sent |
| **Writes** | Only when enabled: one hook line in the Claude Code and Codex settings files, and one status line entry for Claude Code. The original settings are backed up, and turning it off restores them |
| **Sends** | Agent usage logs and prompts stay on your Mac. The app contacts only these:<br>• `status.claude.com` and `status.openai.com` for public service status, while Home is open and after a Claude Code request fails<br>• Claude Code's own `/usage` command, at most once every 15 minutes while Home is open, to show the Fable weekly limit. Claude Code may contact Anthropic; TokenCats keeps only the percentage<br>• `github.com` and `api.github.com`, only if you connect GitHub: to sign in, upload the card, and update the marked section of your profile README<br>• `raw.githubusercontent.com` once a day to look for a new version (Settings › About to turn off) |
| **Analytics** | None |
| **Accounts** | Connecting GitHub is optional. Use your gh login, or grant the TokenCats GitHub App access to your profile repository only |

- When editing settings files, existing settings and hooks from other tools are left alone.
- Hooks take effect in sessions opened or reopened after connecting.
- For Codex, approve the hook once with `/hooks` inside Codex after connecting.
</details>

### Contributing

- The structure is in [ARCHITECTURE.md](ARCHITECTURE.md).
- Working rules are in [CONTRIBUTING.md](CONTRIBUTING.md).
- To add cats or room art, see [art-src/README.md](art-src/README.md).

This project is open source and always open.<br>
New cats, new rooms, new items, and anything else new — we're always looking for contributors to build it with us!

### Thanks to

- TokenCats started from [boring.notch](https://github.com/TheBoredTeam/boring.notch) (GPL-3.0).<br>
  The notch window and its open/close motion come from there; the full list is in [NOTICE.md](NOTICE.md).
- The card font is [Baloo 2](https://fonts.google.com/specimen/Baloo+2).

### License

GPL-3.0

<p align="center">
  <a href="docs/readme/goodnight.mp4"><img src="docs/readme/goodnight.gif" width="840" alt="A black cat nods off in the moonlight, peeks up and dozes off again."></a>
</p>

<p align="center">
  You’ve earned a break, too. 🐾<br>
  If you like the cats, please give TokenCats a ⭐.
</p>
