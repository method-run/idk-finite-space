class_name SteamFriends
extends RefCounted
## The games that the player's Steam friends host: each friend who plays this game in a Steam lobby. Join online lists
## them, so a player joins a friend with a press, and types no number.
##
## Steam tells which game and lobby each friend is in. While the game uses Steam's test app, a friend who plays Steam's
## own test game shows too. Joining that lobby fails, and the screen says why.
##
## It uses only these of GodotSteam's functions: getFriendCount, getFriendByIndex, getFriendPersonaName, and
## getFriendGamePlayed.

## Steam's flag for the player's own friends.
const _IMMEDIATE := 4


## Each friend's game: {"name": the friend's Steam name, "lobby": the lobby's number}, in Steam's order of friends.
static func games(steam: Object) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if steam == null:
		return out
	for i in int(steam.getFriendCount(_IMMEDIATE)):
		var friend: int = steam.getFriendByIndex(i, _IMMEDIATE)
		var played: Variant = steam.getFriendGamePlayed(friend)
		if not played is Dictionary or int(played.get("id", 0)) != SteamApp.APP_ID:
			continue
		var lobby := int(played.get("lobby", 0))
		if lobby != 0:
			out.append({"name": str(steam.getFriendPersonaName(friend)), "lobby": lobby})
	return out
