---
id: privacy
title: Privacy
summary: "What the game collects about you: nothing. What other players see while you play online, and the rules for any future telemetry."
parent: finite-space
kind: guide
order: 1
tags: [system/privacy]
---
# Privacy

Finite Space collects nothing about you. It has no accounts, no analytics and no ads. It never sends data to the people who make it.

This page covers the game in every build: from GitHub, on iPad, and on Steam. It was last changed on 25 December 2026.

## What stays on your computer

The game saves your control layouts on your own computer, so that they are there the next time you play. Godot, the engine, also keeps a log of the game's errors there. The game writes no addresses or Steam IDs into it. Nothing on your computer is sent anywhere.

## What other players see when you play online

Online play needs the machines in a game to find each other. So the other players in your game see some details while you play. The game keeps none of them after the game ends.

- **When you play by address,** the machines in a game see each other's IP addresses. Every direct connection on the internet works this way. When you host, your screen shows your addresses on your own network and on the internet, so that friends can join. For the address on the internet, the game asks your router to open the game's port and to tell the game that address, and this request stays on your own network.
- **When you host by address,** the game also asks a STUN server on the internet which address your computer has there: Cloudflare's server, or Google's when Cloudflare's does not answer. This is one small message, with no name or other detail in it. Like every server that your computer talks to, the server sees your IP address. The game asks once each time you host, and shows the answer only on your screen. Cloudflare and Google handle the message under their own privacy policies. To turn it off, start the game with `stun=off`.
- **When you list your game on your network,** which is off until you turn it on in Host online, the game tells every machine on your own network that it hosts, once a second, so that Join online on those machines can list it. This message holds the game's port, the count of players, the game's build, and a random number. It has no name, and it stays on your own network. The game stops when you turn the list off, when the match starts, or when you stop hosting.
- **When you play over Steam,** the host writes each player's Steam ID into the game's Steam lobby, so that the machines can find each other. Only the players in that lobby can read it, and only your Steam friends can join it. The Join screen reads your friends' Steam names from Steam, to show which friends are hosting. It shows them on your screen only.

Steam keeps its own records of your account and what you play, under Valve's privacy policy, not this one.

## Telemetry in the future

The game may one day send reports on which features people use and how well online play runs, to help make the game better. If it does, these rules apply:

- The reports are anonymous. They have no name, no account, no Steam ID, no IP address and no ID that stays the same between games. The server that gets them keeps no IP addresses.
- The game asks before it sends any report, unless the reports are anonymous as above. Then it may send them by default, and you can turn them off in the game's settings at any time.
- The game never sends what you type, your friends list, or anything about your computer that could pick you out.
- This page says what each report holds before the game sends any.

## Changes to this page

When the game starts to collect anything, this page changes first. The [repository's history](https://github.com/method-run/idk-finite-space/commits/main/docs/privacy.md) shows every change to it.

## Questions

Ask in the game's [GitHub issues](https://github.com/method-run/idk-finite-space/issues).
