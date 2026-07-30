# ParrotWhisperer

An addon for WoW Classic Era / Hardcore / Season of Discovery that lets you whisper everyone in your `/who` search results with one click. Built for guild recruiters, HC death-announcers, and anyone who needs to mass-whisper at scale without spamming.

## What it does

- **Hooks into the `/who` frame** — opens a side panel automatically whenever you bring up the Who window
- **Type once, send to all** — write your message, click "Send to All", and ParrotWhisperer whispers each player in the search results sequentially
- **Respects WoW limits** — character counter (255 max per whisper), 2-second delay between messages so you don't trip Blizzard's anti-spam
- **Skips people who are busy** — "Exclude busy (dungeon/raid)" is on by default and drops anyone whose `/who` zone is a dungeon or raid, so you're not pinging a group mid-Deadmines
- **Skips people you've already reached** — "Exclude already messaged" is on by default and remembers every recipient for the session; untick it to deliberately send a second, different message to the same list
- **Movable side panel** — drag to reposition, hide/show with the toggle button

## Install

1. Download or clone this repo
2. Drop the `ParrotWhisperer` folder into `World of Warcraft/_classic_era_/Interface/AddOns/`
3. Restart the game (or `/reload`)

## How to use

1. Open the Who window (`/who guildname` or the Social UI)
2. Search for whatever players you want to message (e.g. all Mages on your realm, all level 60s, etc.)
3. The Parrot Whisperer panel appears next to the Who frame
4. Type your message
5. Leave the two **Exclude** boxes ticked to skip anyone currently in an instance and anyone you've already whispered this session — untick either to widen the net
6. Click **Send to All** — sit back while it whispers each player one at a time

## Recommended uses

- **Guild recruitment** — search "level 50-60 priest", whisper a tailored pitch
- **HC death announcements** — broadcast to friends/guildmates without manual whispering
- **SoD rune sharing** — locate everyone of your class+spec and message rune trade offers
- **Server events** — invite the server's online warriors to a tank meetup

## Notes

- Use responsibly — Blizzard can suspend accounts for chat spam, even if your messages are well-intentioned
- 2-second delay between whispers is the safe minimum; don't reduce it
- Works alongside existing Who-frame addons; the hook is non-destructive
