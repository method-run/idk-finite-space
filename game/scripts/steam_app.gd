class_name SteamApp
extends RefCounted
## Starts Steam for the game, once, when a player hosts or joins over Steam. Offline play and play over ENet never
## start it, so the game runs the same without Steam.
##
## Steam is in the game when scripts/godotsteam.sh put GodotSteam in game/addons/godotsteam/, as `npm run build:steam`
## does for a Steam build. The builds from GitHub have no Steam: see docs/steam-builds.md. The Steam client must run on
## the computer, with a player logged in.

## The game's Steam app ID. 480 is Steam's own test app, Spacewar, until the game has its own. Steam shows players as
## playing Spacewar while it is 480.
const APP_ID := 480
## Steam's own test app.
const TEST_APP_ID := 480
## GodotSteam's value for a Steam that started.
const _STARTED := 0

## Why Steam did not start, for the screen. Empty when it started, or before anything asked for it.
static var error := ""
static var _steam: Object


## True when this build has GodotSteam.
static func in_build() -> bool:
	return Engine.has_singleton("Steam")


## Steam, started: GodotSteam's Steam singleton. Null when this build has no Steam, or when Steam does not start. Then
## error says why.
static func steam() -> Object:
	if _steam != null:
		return _steam
	if not in_build():
		error = "This build of the game has no Steam."
		return null
	var singleton := Engine.get_singleton("Steam")
	var result: Variant = singleton.steamInitEx(APP_ID, false)
	var status: int = result.get("status", -1) if result is Dictionary else -1
	if status != _STARTED:
		var why: String = result.get("verbal", "") if result is Dictionary else ""
		error = "Steam did not start. Is Steam running, with a player logged in?" + ("\n(%s)" % why if why != "" else "")
		return null
	error = ""
	_steam = singleton
	return _steam
