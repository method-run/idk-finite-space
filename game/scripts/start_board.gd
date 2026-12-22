class_name StartBoard
extends Control
## Everything on the start screen around the player cards: the title, the game mode and the game length at the top,
## the level that leads the vote, the side cards, and Quit, Credits, and Start at the bottom. See Intro.
##
## What a player is on is gold. When more than one player is on the same place, each player after the first has a
## mote of light in their colour that circles it. See FocusMotes.

## The words for each rule, before its count, and the word after its count.
const RULE_WORDS := {"none": "No limit", "kills": "First to", "lives": "Lives"}
const COUNT_WORDS := {"kills": "kills", "lives": "each, last ship standing"}
## What each hazard level does, for now.
const HAZARD_NOTES: Array[String] = ["No drones", "3 drones", "The level's own drones", "20 drones", "30 drones"]
## The lines that Join online will show while it joins, and when it fails. Nothing shows them yet.
const JOIN_STATUS := {
	"joining": "Joining %s…",
	"no_answer": "No answer: the game may be full, or the address wrong",
	"lag": "Refused: lag too high",
	"lost": "Lost the connection",
	"version": "This game is a different version",
}

var lobby: Lobby
## Where each part goes: see StartLayout.of().
var layout := {}
## The place that each player on this machine is on, by player id.
var focus := {}
## Short notes, by place, such as "Press again to quit".
var notes := {}
## What the Join locally card says.
var join_hint := ""
var _time := 0.0


func _init() -> void:
	material = StartDraw.shimmer()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## The players on this machine who are on a place, by number.
func players_on(place: String) -> Array[LobbyPlayer]:
	var out: Array[LobbyPlayer] = []
	if lobby == null:
		return out
	for player in lobby.local_players():
		if focus.get(player.id, "") == place:
			out.append(player)
	return out


func _draw() -> void:
	if lobby == null or layout.is_empty():
		return
	StartDraw.text(self, Vector2(layout["title"].position.x, layout["title"].get_center().y), "Finite Space", 36, StartDraw.RAINBOW)
	_draw_mode(layout["mode"])
	_draw_length(layout["length"])
	_draw_level(layout["level"])
	_draw_join_here(layout["join_here"])
	_draw_host(layout["host"])
	_draw_join(layout["join"])
	_draw_bots(layout["bots"])
	_draw_hazards(layout["hazards"])
	_draw_buttons()


## The colour of a place: gold when a player is on it.
func _colour_of(place: String, otherwise: Color) -> Color:
	return StartDraw.GOLD if not players_on(place).is_empty() else otherwise


## Draws a label with the motes of the players after the first who are on its place: the motes behind it, the label,
## then the motes in front of it.
func _with_motes(place: String, rect: Rect2, draw_label: Callable) -> void:
	var on := players_on(place)
	for i in range(1, on.size()):
		FocusMotes.draw(self, _time, lobby.number_of(on[i].id), rect, Palette.COLOURS[on[i].hue], false)
	draw_label.call()
	for i in range(1, on.size()):
		FocusMotes.draw(self, _time, lobby.number_of(on[i].id), rect, Palette.COLOURS[on[i].hue], true)


## Draws the choice of a setting for everyone at a point, with the motes of its place, and returns its width. It has
## arrows only when player 1 here can change it.
func _choice(place: String, at: Vector2, value: String, size: int, otherwise := StartDraw.VALUE) -> float:
	var shared := lobby.can_change_shared(_first_id())
	var width := StartDraw.choice_width(self, value, size) if shared else StartDraw.text_width(self, value, size)
	var rect := Rect2(at.x, at.y - size * 0.7, width, size * 1.4)
	_with_motes(place, rect, func() -> void: StartDraw.choice(self, at, value, size, _colour_of(place, otherwise), shared))
	return width


func _draw_mode(rect: Rect2) -> void:
	var size := 20
	var name: String = Lobby.MODE_NAMES[lobby.mode]
	var soon := "Team match, Story mode: coming soon"
	if notes.has("mode"):
		soon = notes["mode"]
	var small := 14
	var width := StartDraw.choice_width(self, name, size) + 18.0 + StartDraw.text_width(self, soon, small)
	var x := rect.get_center().x - width / 2.0
	var y := rect.get_center().y
	x += _choice("mode", Vector2(x, y), name, size) + 18.0
	StartDraw.text(self, Vector2(x, y), soon, small, StartDraw.VALUE if notes.has("mode") else StartDraw.DIM)


func _draw_length(rect: Rect2) -> void:
	var size := 18
	var lead := "Game length:"
	var rule_words: String = RULE_WORDS[lobby.rule]
	var count := str(lobby.rule_count)
	var after: String = COUNT_WORDS.get(lobby.rule, "")
	var width := StartDraw.text_width(self, lead, size) + 12.0 + StartDraw.choice_width(self, rule_words, size)
	if lobby.rule != "none":
		width += 10.0 + StartDraw.choice_width(self, count, size) + 10.0 + StartDraw.text_width(self, after, size)
	var x := rect.get_center().x - width / 2.0
	var y := rect.get_center().y
	StartDraw.text(self, Vector2(x, y), lead, size, StartDraw.RAINBOW)
	x += StartDraw.text_width(self, lead, size) + 12.0
	x += _choice("rule", Vector2(x, y), rule_words, size) + 10.0
	if lobby.rule != "none":
		x += _choice("count", Vector2(x, y), count, size) + 10.0
		StartDraw.text(self, Vector2(x, y), after, size, StartDraw.VALUE)


func _draw_level(rect: Rect2) -> void:
	var leading := lobby.leading_levels()
	var names: Array[String] = []
	for level in leading:
		names.append(Levels.ALL[level]["name"])
	var right := rect.end.x
	StartDraw.right(self, Vector2(right, rect.position.y + 9.0), "LEVEL", 13, StartDraw.RAINBOW)
	StartDraw.right(self, Vector2(right, rect.position.y + 32.0), " / ".join(names), 22, StartDraw.VALUE)
	var note := "Tie: Start picks one at random" if leading.size() > 1 else _votes_note(leading[0])
	StartDraw.right(self, Vector2(right, rect.position.y + 56.0), note, 13, StartDraw.NOTE)


func _votes_note(level: int) -> String:
	var count := lobby.votes()[level]
	return "%d of %d %s" % [count, lobby.players.size(), "vote" if lobby.players.size() == 1 else "votes"]


## A side card's frame and title. Returns the room under the title.
func _side_card(rect: Rect2, title: String, faint := false) -> Rect2:
	StartDraw.outline(self, rect, StartDraw.FAINT_RAINBOW if faint else StartDraw.RAINBOW, 1.6, 10.0)
	StartDraw.text(self, rect.position + Vector2(14.0, 20.0), title, 15, StartDraw.FAINT_RAINBOW if faint else StartDraw.RAINBOW)
	return Rect2(rect.position.x + 14.0, rect.position.y + 36.0, rect.size.x - 28.0, rect.size.y - 46.0)


func _wrapped(at: Vector2, width: float, words: String, size: int, colour: Color, lines := -1) -> void:
	var font := StartDraw.font(self)
	draw_multiline_string(font, at + Vector2(0.0, font.get_ascent(size)), words, HORIZONTAL_ALIGNMENT_LEFT, width, size, lines, colour)


func _draw_join_here(rect: Rect2) -> void:
	var room := _side_card(rect, "JOIN LOCALLY")
	_wrapped(room.position, room.size.x, join_hint, 14, StartDraw.VALUE, 3)


## A button that does not work yet: faint, with its name.
func _soon_button(rect: Rect2, name: String) -> void:
	StartDraw.outline(self, rect, StartDraw.DIM, 1.2, 6.0)
	StartDraw.centred(self, rect.get_center(), name, 13, StartDraw.DIM)


func _draw_host(rect: Rect2) -> void:
	var room := _side_card(rect, "HOST ONLINE", true)
	StartDraw.right(self, Vector2(rect.end.x - 14.0, rect.position.y + 20.0), "Coming soon", 13, StartDraw.NOTE)
	var y := room.position.y
	var line := clampf((room.size.y - 4.0) / 6.0, 18.0, 30.0)
	_soon_button(Rect2(room.position.x, y, room.size.x, line - 4.0), "Host")
	y += line
	StartDraw.text(self, Vector2(room.position.x, y + line / 2.0), "Name and address", 13, StartDraw.DIM)
	StartDraw.right(self, Vector2(room.end.x, y + line / 2.0), "Port %d" % EnetConnection.PORT, 13, StartDraw.DIM)
	y += line
	_soon_button(Rect2(room.position.x, y, room.size.x, line - 4.0), "Invite friends")
	y += line
	StartDraw.text(self, Vector2(room.position.x, y + line / 2.0), "Players joined: %d of %d" % [lobby.players.size(), Screens.MOST_PLAYERS], 13, StartDraw.DIM)
	y += line
	_soon_button(Rect2(room.position.x, y, room.size.x, line - 4.0), "Stop hosting")


func _draw_join(rect: Rect2) -> void:
	var room := _side_card(rect, "JOIN ONLINE", true)
	StartDraw.right(self, Vector2(rect.end.x - 14.0, rect.position.y + 20.0), "Coming soon", 13, StartDraw.NOTE)
	var y := room.position.y
	var line := clampf((room.size.y - 4.0) / 7.0, 18.0, 30.0)
	StartDraw.text(self, Vector2(room.position.x, y + line / 2.0), "Games on this network", 13, StartDraw.DIM)
	y += line
	StartDraw.text(self, Vector2(room.position.x + 8.0, y + line / 2.0), "Host name", 13, StartDraw.DIM)
	StartDraw.right(self, Vector2(room.end.x, y + line / 2.0), "1 of 4 players", 13, StartDraw.DIM)
	y += line
	var field := Rect2(room.position.x, y, room.size.x, line - 4.0)
	StartDraw.outline(self, field, StartDraw.DIM, 1.2, 4.0)
	StartDraw.text(self, Vector2(field.position.x + 8.0, field.get_center().y), "Address", 13, StartDraw.DIM)
	y += line
	_soon_button(Rect2(room.position.x, y, room.size.x, line - 4.0), "Join a friend")
	y += line
	_soon_button(Rect2(room.position.x, y, room.size.x, line - 4.0), "Cancel")
	y += line
	StartDraw.text(self, Vector2(room.position.x, y + line / 2.0), JOIN_STATUS["joining"] % "192.168.1.20", 13, StartDraw.DIM)


func _draw_bots(rect: Rect2) -> void:
	var room := _side_card(rect, "BOTS")
	var shared := lobby.can_change_shared(_first_id())
	StartDraw.right(self, Vector2(rect.end.x - 14.0, rect.position.y + 20.0), str(lobby.bots.size()), 15, StartDraw.VALUE)
	var bar_height := 34.0
	var line := minf((room.size.y - bar_height - 8.0) / Setup.MOST_BOTS, 32.0)
	if lobby.bots.is_empty():
		StartDraw.text(self, Vector2(room.position.x, room.position.y + line / 2.0), "No bots", 15, StartDraw.NOTE)
	for i in lobby.bots.size():
		var y := room.position.y + i * line + line / 2.0
		var place := "bot_%d" % i
		StartDraw.text(self, Vector2(room.position.x, y), "Bot %d" % (i + 1), 15, _colour_of(place, StartDraw.RAINBOW))
		var difficulty: String = Setup.DIFFICULTIES[lobby.bots[i]]
		var width := StartDraw.choice_width(self, difficulty, 15) if shared else StartDraw.text_width(self, difficulty, 15)
		_choice(place, Vector2(room.end.x - width, y), difficulty, 15)
	var bar := Rect2(room.position.x, room.end.y - bar_height, room.size.x, bar_height)
	var half := Rect2(bar.position, Vector2(bar.size.x / 2.0, bar.size.y))
	var add := lobby.bots.size() < Setup.MOST_BOTS
	var remove := not lobby.bots.is_empty()
	StartDraw.outline(self, bar, StartDraw.RAINBOW, 1.6, 8.0)
	draw_line(Vector2(bar.get_center().x, bar.position.y + 6.0), Vector2(bar.get_center().x, bar.end.y - 6.0), StartDraw.RAINBOW, 1.6, true)
	for entry: Array in [["bots_add", half, "+", add], ["bots_remove", Rect2(half.position + Vector2(half.size.x, 0.0), half.size), "−", remove]]:
		var place: String = entry[0]
		var box: Rect2 = entry[1]
		var colour := _colour_of(place, StartDraw.VALUE if entry[3] else StartDraw.DIM)
		if not players_on(place).is_empty():
			StartDraw.outline(self, box.grow(-3.0), StartDraw.GOLD, 2.0, 6.0)
		_with_motes(place, box.grow(-6.0), func() -> void: StartDraw.centred(self, box.get_center(), entry[2], 24, colour))


func _draw_hazards(rect: Rect2) -> void:
	var room := _side_card(rect, "HAZARDS")
	var name: String = Lobby.HAZARDS[lobby.hazards]
	var y := room.position.y + 16.0
	var width := StartDraw.choice_width(self, name, 18)
	_choice("hazards", Vector2(room.get_center().x - width / 2.0, y), name, 18)
	# The slider: a track with a notch for each level, and a knob at the level.
	var track_y := y + 38.0
	var left := room.position.x + 8.0
	var right := room.end.x - 8.0
	var colour := _colour_of("hazards", StartDraw.RAINBOW)
	draw_line(Vector2(left, track_y), Vector2(right, track_y), colour, 2.0, true)
	for i in Lobby.HAZARDS.size():
		var x := lerpf(left, right, float(i) / (Lobby.HAZARDS.size() - 1))
		draw_line(Vector2(x, track_y - 6.0), Vector2(x, track_y + 6.0), colour, 1.6, true)
	var knob := Vector2(lerpf(left, right, float(lobby.hazards) / (Lobby.HAZARDS.size() - 1)), track_y)
	draw_circle(knob, 8.0, StartDraw.BACKGROUND, true, -1.0, true)
	draw_circle(knob, 8.0, colour, false, 2.0, true)
	draw_circle(knob, 3.5, colour, true, -1.0, true)
	StartDraw.centred(self, Vector2(room.get_center().x, track_y + 30.0), HAZARD_NOTES[lobby.hazards], 14, StartDraw.NOTE)
	if room.size.y > 130.0:
		_wrapped(Vector2(room.position.x, track_y + 50.0), room.size.x, "Drones now. Asteroids later.", 13, StartDraw.DIM, 2)


func _draw_buttons() -> void:
	var size := 18
	for place: String in ["quit", "credits"]:
		var rect: Rect2 = layout[place]
		var name := "Quit" if place == "quit" else "Credits & licences"
		var colour := _colour_of(place, StartDraw.RAINBOW)
		_with_motes(place, rect, func() -> void: StartDraw.button(self, rect, name, size, colour, 2.2 if colour == StartDraw.GOLD else 1.6))
	var start: Rect2 = layout["start"]
	var ready := lobby.all_ready()
	var on := not players_on("start").is_empty()
	var outline := StartDraw.GOLD if on else (StartDraw.RAINBOW if ready else StartDraw.DIM)
	if ready:
		StartDraw.fill(self, start, Color(StartDraw.GOLD, 0.12 + 0.08 * sin(_time * 4.0)))
	_with_motes("start", start, func() -> void:
		StartDraw.outline(self, start, outline, 2.2 if on else 1.6)
		StartDraw.centred(self, start.get_center(), "Start", size + 2, (StartDraw.GOLD if on else StartDraw.VALUE) if ready else StartDraw.DIM))
	var middle := start.get_center().y
	var waiting := lobby.not_ready()
	var note := "Everyone is ready" if ready else "Waiting for " + ", ".join(waiting.map(func(player: LobbyPlayer) -> String: return "Player %d" % lobby.number_of(player.id)))
	if notes.has("start"):
		note = notes["start"]
	StartDraw.right(self, Vector2(start.position.x - 14.0, middle), note, 14, StartDraw.GOLD if ready else StartDraw.NOTE)
	if notes.has("quit"):
		var quit: Rect2 = layout["quit"]
		StartDraw.text(self, Vector2(quit.end.x + 14.0, middle), notes["quit"], 14, StartDraw.GOLD)


## The id of this machine's player 1, or 0.
func _first_id() -> int:
	var first := lobby.first_local()
	return first.id if first != null else 0
