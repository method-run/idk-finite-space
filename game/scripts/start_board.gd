class_name StartBoard
extends Control
## Everything on the start screen around the player cards: the title, the game mode, Classic or Snake (see Snake), and
## the game length at the top, the level that leads the vote, the side cards, and Quit, Credits, and Start at the
## bottom. See Intro.
##
## Every player shares these places. What a player can use here is in the rainbow. What a player is on is gold, and
## every player on a place has a mote of light in their colour that circles it. See FocusMotes. A player's cursor
## takes the place of their mote while it is over the place: see pointing.
##
## Each place is also a target for the players' cursors: see targets().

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
## How tall the + and − bar at the bottom of the Bots card is.
const BAR_HEIGHT := 36.0
## How round the corners of the side cards are.
const SIDE_ROUND := 10.0
## The size of the level's name at the top right. Like every size on the start screen, it never depends on the words:
## see level_lines().
const LEVEL_SIZE := 22
## The sizes of the words of the game mode, the game length, and the Hazards' level.
const MODE_SIZE := 20
## The room between the game mode, Classic or Snake, and the note after them.
const MODE_GAP := 18.0
const LENGTH_SIZE := 18
const HAZARDS_SIZE := 18
## How tall the target of a choice at the top is, for a cursor.
const CHOICE_HEIGHT := 30.0

var lobby: Lobby
## Where each part goes: see StartLayout.of().
var layout := {}
## The place that each player on this machine is on, by player id.
var focus := {}
## Short notes, by place, such as "Press again to quit".
var notes := {}
## What the Join locally card says.
var join_hint := ""
## The place that each player's cursor is over, by player id. The cursor shows the player there, in their colour, so
## it takes the place of their mote. See motes_on().
var pointing := {}
var _time := 0.0
## The orbit of each player's mote, by player id. Each is picked at random: see FocusMotes.random_orbit().
var _orbits := {}
var _random := RandomNumberGenerator.new()


func _init() -> void:
	material = StartDraw.board_look()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_random.randomize()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## The players on this machine who are on a place, in player order.
func players_on(place: String) -> Array[LobbyPlayer]:
	var out: Array[LobbyPlayer] = []
	if lobby == null or place == "":
		return out
	for player in lobby.local_players():
		if focus.get(player.id, "") == place:
			out.append(player)
	return out


## The players who have a mote on a place: every player on it, when it is shared, but a player whose cursor is over
## it. A player's own card has none.
func motes_on(place: String) -> Array[LobbyPlayer]:
	var out: Array[LobbyPlayer] = []
	if not StartFocus.is_shared(place):
		return out
	for player in players_on(place):
		if pointing.get(player.id, "") != place:
			out.append(player)
	return out


## The orbit of a player's mote. A player keeps their orbit while the start screen is open.
func orbit_of(id: int) -> Dictionary:
	if not _orbits.has(id):
		_orbits[id] = FocusMotes.random_orbit(_random)
	return _orbits[id]


func _draw() -> void:
	if lobby == null or layout.is_empty():
		return
	StartDraw.text(self, Vector2(layout["title"].position.x, layout["title"].get_center().y), "Finite Space", 36, Color.WHITE)
	_draw_mode()
	_draw_length()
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


## True when the players here can change the settings for everyone. Then their values have arrows.
func _can_change() -> bool:
	var first := lobby.first_local()
	return first != null and lobby.can_change_shared(first.id)


## Draws a label with the motes of the players who are on its place: the motes behind it, the label, then the motes in
## front of it.
func _with_motes(place: String, rect: Rect2, draw_label: Callable) -> void:
	var on := motes_on(place)
	for player in on:
		FocusMotes.draw(self, _time, orbit_of(player.id), rect, Palette.COLOURS[player.hue], false)
	draw_label.call()
	for player in on:
		FocusMotes.draw(self, _time, orbit_of(player.id), rect, Palette.COLOURS[player.hue], true)


## Draws the choice of a setting for everyone at a point, with the motes of its place, and returns its width. It has
## arrows only when the players here can change it.
func _choice(place: String, at: Vector2, value: String, size: int, otherwise := StartDraw.RAINBOW) -> float:
	var arrows := _can_change()
	var width := _choice_width(value, size)
	var rect := Rect2(at.x, at.y - size * 0.7, width, size * 1.4)
	_with_motes(place, rect, func() -> void: StartDraw.choice(self, at, value, size, _colour_of(place, otherwise), arrows))
	return width


## How wide the choice of a setting for everyone is: with its arrows, when the players here can change it.
func _choice_width(value: String, size: int) -> float:
	return StartDraw.choice_width(self, value, size) if _can_change() else StartDraw.text_width(self, value, size)


## Draws the game mode, then Classic or Snake, then the note.
func _draw_mode() -> void:
	var at := _mode_at()
	_choice("mode", at, _mode_name(), MODE_SIZE)
	var snake_at := _snake_at()
	var x := snake_at.x + _choice("snake", snake_at, _snake_name(), MODE_SIZE) + MODE_GAP
	var noted := notes.has("mode") or notes.has("snake")
	StartDraw.text(self, Vector2(x, at.y), _mode_note(), 14, StartDraw.VALUE if noted else StartDraw.DIM)


func _mode_name() -> String:
	return Lobby.MODE_NAMES[lobby.mode]


func _snake_name() -> String:
	return Snake.mode_name(lobby.snake)


## The words after the game mode and Classic or Snake: the modes that are coming soon, or for a moment after a press,
## its note.
func _mode_note() -> String:
	return notes.get("snake", notes.get("mode", "Team match, Story mode: coming soon"))


## Where the game mode's choice starts: its left end and middle. The game mode, Classic or Snake, and the words after
## them are in the middle of the top.
func _mode_at() -> Vector2:
	var rect: Rect2 = layout["mode"]
	var width := StartDraw.choice_width(self, _mode_name(), MODE_SIZE) + MODE_GAP \
			+ StartDraw.choice_width(self, _snake_name(), MODE_SIZE) + MODE_GAP + StartDraw.text_width(self, _mode_note(), 14)
	return Vector2(rect.get_center().x - width / 2.0, rect.get_center().y)


## Where the choice of Classic or Snake starts: its left end and middle, after the game mode.
func _snake_at() -> Vector2:
	var at := _mode_at()
	return Vector2(at.x + _choice_width(_mode_name(), MODE_SIZE) + MODE_GAP, at.y)


func _draw_length() -> void:
	var at := _length_at()
	StartDraw.text(self, at["lead"], "Game length:", LENGTH_SIZE, StartDraw.RAINBOW)
	_choice("rule", at["rule"], RULE_WORDS[lobby.rule], LENGTH_SIZE)
	if lobby.rule != "none":
		_choice("count", at["count"], str(lobby.rule_count), LENGTH_SIZE)
		StartDraw.text(self, at["after"], COUNT_WORDS[lobby.rule], LENGTH_SIZE, StartDraw.RAINBOW)


## Where each part of the game length starts, its left end and middle: "lead", the words before the rule; "rule", the
## rule's choice; and for a rule with a count, "count", its choice, and "after", the words after it. Together they are
## in the middle of the top.
func _length_at() -> Dictionary:
	var rect: Rect2 = layout["length"]
	var lead := "Game length:"
	var rule_words: String = RULE_WORDS[lobby.rule]
	var count := str(lobby.rule_count)
	var width := StartDraw.text_width(self, lead, LENGTH_SIZE) + 12.0 + StartDraw.choice_width(self, rule_words, LENGTH_SIZE)
	if lobby.rule != "none":
		width += 10.0 + StartDraw.choice_width(self, count, LENGTH_SIZE) + 10.0 + StartDraw.text_width(self, COUNT_WORDS[lobby.rule], LENGTH_SIZE)
	var x := rect.get_center().x - width / 2.0
	var y := rect.get_center().y
	var out := {"lead": Vector2(x, y)}
	x += StartDraw.text_width(self, lead, LENGTH_SIZE) + 12.0
	out["rule"] = Vector2(x, y)
	if lobby.rule != "none":
		x += _choice_width(rule_words, LENGTH_SIZE) + 10.0
		out["count"] = Vector2(x, y)
		x += _choice_width(count, LENGTH_SIZE) + 10.0
		out["after"] = Vector2(x, y)
	return out


## The level that leads the vote, at the top right. Levels that tie show together, and Start picks one at random.
func _draw_level(rect: Rect2) -> void:
	var lines := level_lines()
	var step := LEVEL_SIZE * 1.25
	var top: float = layout["title"].get_center().y - step * (lines.size() - 1) / 2.0
	for i in lines.size():
		StartDraw.right(self, Vector2(rect.end.x, top + i * step), lines[i], LEVEL_SIZE, StartDraw.VALUE)


## The lines of the level at the top right: the name of the level that leads the vote, or the names of the levels that
## tie, with " / " between them. A name that does not fit on the line goes on to the next line, so the words keep
## their size.
func level_lines() -> Array[String]:
	var width: float = layout["level"].size.x
	var lines: Array[String] = []
	var line := ""
	for level in lobby.leading_levels():
		var name: String = Levels.ALL[level]["name"]
		if line != "" and StartDraw.text_width(self, line + " / " + name, LEVEL_SIZE) > width:
			lines.append(line + " /")
			line = name
		else:
			line = name if line == "" else line + " / " + name
	lines.append(line)
	return lines


## A side card's frame and title, gold when a player is on the card, with the motes of the players on it around the
## title. Returns the room under the title.
func _side_card(place: String, rect: Rect2, title: String, faint := false) -> Rect2:
	var colour := _colour_of(place, StartDraw.FAINT_RAINBOW if faint else StartDraw.RAINBOW)
	StartDraw.outline(self, rect, colour, 2.0 if colour == StartDraw.GOLD else 1.6, SIDE_ROUND)
	var at := rect.position + Vector2(14.0, 20.0)
	var title_rect := Rect2(at.x, at.y - 10.0, StartDraw.text_width(self, title, 15), 20.0)
	_with_motes(place, title_rect, func() -> void: StartDraw.text(self, at, title, 15, colour))
	return _room_of(rect)


## The room under a side card's title.
static func _room_of(rect: Rect2) -> Rect2:
	return Rect2(rect.position.x + 14.0, rect.position.y + 36.0, rect.size.x - 28.0, rect.size.y - 46.0)


func _wrapped(at: Vector2, width: float, words: String, size: int, colour: Color, lines := -1) -> void:
	var font := StartDraw.font(self)
	draw_multiline_string(font, at + Vector2(0.0, font.get_ascent(size)), words, HORIZONTAL_ALIGNMENT_LEFT, width, size, lines, colour)


func _draw_join_here(rect: Rect2) -> void:
	var room := _side_card("join_here", rect, "JOIN LOCALLY")
	_wrapped(room.position, room.size.x, join_hint, 14, StartDraw.VALUE, 3)


## The words "Coming soon" at the top right of a card that is coming soon: gold for a moment after a player presses it.
func _coming_soon(place: String, rect: Rect2) -> void:
	StartDraw.right(self, Vector2(rect.end.x - 14.0, rect.position.y + 20.0), "Coming soon", 13, StartDraw.GOLD if notes.has(place) else StartDraw.RAINBOW)


## A button that does not work yet: a faint outline, with its name.
func _soon_button(rect: Rect2, name: String) -> void:
	StartDraw.outline(self, rect, StartDraw.FAINT_RAINBOW, 1.2, 6.0)
	StartDraw.centred(self, rect.get_center(), name, 13, StartDraw.FAINT_RAINBOW)


func _draw_host(rect: Rect2) -> void:
	var room := _side_card("host", rect, "HOST ONLINE", true)
	_coming_soon("host", rect)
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
	var room := _side_card("join", rect, "JOIN ONLINE", true)
	_coming_soon("join", rect)
	var y := room.position.y
	var line := clampf((room.size.y - 4.0) / 7.0, 18.0, 30.0)
	StartDraw.text(self, Vector2(room.position.x, y + line / 2.0), "Games on this network", 13, StartDraw.DIM)
	y += line
	StartDraw.text(self, Vector2(room.position.x + 8.0, y + line / 2.0), "Host name", 13, StartDraw.DIM)
	StartDraw.right(self, Vector2(room.end.x, y + line / 2.0), "1 of 4 players", 13, StartDraw.DIM)
	y += line
	var field := Rect2(room.position.x, y, room.size.x, line - 4.0)
	StartDraw.outline(self, field, StartDraw.FAINT_RAINBOW, 1.2, 4.0)
	StartDraw.text(self, Vector2(field.position.x + 8.0, field.get_center().y), "Address", 13, StartDraw.FAINT_RAINBOW)
	y += line
	_soon_button(Rect2(room.position.x, y, room.size.x, line - 4.0), "Join a friend")
	y += line
	_soon_button(Rect2(room.position.x, y, room.size.x, line - 4.0), "Cancel")
	y += line
	StartDraw.text(self, Vector2(room.position.x, y + line / 2.0), JOIN_STATUS["joining"] % "192.168.1.20", 13, StartDraw.DIM)


## The Bots card: a row for each bot, with its difficulty, and + and − in one bar across the bottom of the card.
func _draw_bots(rect: Rect2) -> void:
	var room := _side_card("", rect, "BOTS")
	StartDraw.right(self, Vector2(rect.end.x - 14.0, rect.position.y + 20.0), str(lobby.bots.size()), 15, StartDraw.RAINBOW)
	if lobby.bots.is_empty():
		StartDraw.text(self, Vector2(room.position.x, room.position.y + _bot_line() / 2.0), "No bots", 15, StartDraw.NOTE)
	var rows := _bot_rows()
	for i in rows.size():
		var at: Vector2 = rows[i]["at"]
		var place := "bot_%d" % i
		StartDraw.text(self, Vector2(room.position.x, at.y), "Bot %d" % (i + 1), 15, _colour_of(place, StartDraw.RAINBOW))
		_choice(place, at, rows[i]["value"], 15)
	_draw_split_bar(_bots_bar())


## The + and − bar along the bottom of the Bots card.
func _bots_bar() -> Rect2:
	var rect: Rect2 = layout["bots"]
	return Rect2(rect.position.x, rect.end.y - BAR_HEIGHT, rect.size.x, BAR_HEIGHT)


## How tall each bot's row is on the Bots card.
func _bot_line() -> float:
	var room := _room_of(layout["bots"])
	return minf((_bots_bar().position.y - 8.0 - room.position.y) / Setup.MOST_BOTS, 32.0)


## Each bot's row on the Bots card: {rect, at, value}, with at where the choice of its difficulty starts, its left end
## and middle. The choice ends at the right of the card.
func _bot_rows() -> Array:
	var room := _room_of(layout["bots"])
	var line := _bot_line()
	var out: Array = []
	for i in lobby.bots.size():
		var y := room.position.y + i * line + line / 2.0
		var difficulty: String = Setup.DIFFICULTIES[lobby.bots[i]]
		out.append({
			"rect": Rect2(room.position.x, y - line / 2.0, room.size.x, line),
			"at": Vector2(room.end.x - _choice_width(difficulty, 15), y), "value": difficulty,
		})
	return out


## + and − as one button split in two. It fills the bottom of the Bots card: a straight line splits it from the card
## above, another splits its halves, and the card's round corners frame it.
func _draw_split_bar(bar: Rect2) -> void:
	var halves := StartDraw.halves(bar)
	var entries := [["bots_add", "+", lobby.bots.size() < Setup.MOST_BOTS], ["bots_remove", "−", not lobby.bots.is_empty()]]
	for i in entries.size():
		var place: String = entries[i][0]
		var box: Rect2 = halves[i][0]
		if not players_on(place).is_empty():
			StartDraw.fill(self, box.grow(-1.0), Color(StartDraw.GOLD, 0.12), SIDE_ROUND, halves[i][1])
		var colour := _colour_of(place, StartDraw.RAINBOW if entries[i][2] else StartDraw.DIM)
		var symbol: String = entries[i][1]
		_with_motes(place, box.grow(-8.0), func() -> void: StartDraw.centred(self, box.get_center(), symbol, 24, colour))
	StartDraw.bar_lines(self, bar, StartDraw.RAINBOW, true)


func _draw_hazards(rect: Rect2) -> void:
	var room := _side_card("", rect, "HAZARDS")
	var parts := _hazards_at()
	_choice("hazards", parts["at"], parts["value"], HAZARDS_SIZE)
	# The slider: a track with a notch for each level, and a knob at the level.
	var track_y: float = parts["track"]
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


## Where the Hazards' level shows: "at", where its choice starts, its left end and middle; "value", the level's name;
## "width", the choice's width; and "track", how high the slider under it is.
func _hazards_at() -> Dictionary:
	var room := _room_of(layout["hazards"])
	var name: String = Lobby.HAZARDS[lobby.hazards]
	var y := room.position.y + 16.0
	var width := _choice_width(name, HAZARDS_SIZE)
	return {"at": Vector2(room.get_center().x - width / 2.0, y), "value": name, "width": width, "track": y + 38.0}


## What a cursor can point at here, for MenuCursor: each place, and the arrows of each value that the players here can
## change, in the canvas's coordinates. Intro gives each player only the places that they can use: see
## StartFocus.places().
##
## A side card is one place, so the whole card is its target. So is the Hazards card, with the arrows of its level. A
## bot's whole row is its place. + and − are a target each.
func targets() -> Array:
	var out: Array = []
	if lobby == null or layout.is_empty():
		return out
	var height := CHOICE_HEIGHT
	_add_choice(out, "mode", _mode_at(), _mode_name(), MODE_SIZE, height)
	_add_choice(out, "snake", _snake_at(), _snake_name(), MODE_SIZE, height)
	var length := _length_at()
	_add_choice(out, "rule", length["rule"], RULE_WORDS[lobby.rule], LENGTH_SIZE, height)
	if lobby.rule != "none":
		_add_choice(out, "count", length["count"], str(lobby.rule_count), LENGTH_SIZE, height)
	for place: String in StartFocus.SIDE:
		out.append(MenuCursor.target(place, layout[place]))
	var rows := _bot_rows()
	for i in rows.size():
		var row: Rect2 = rows[i]["rect"]
		if _can_change():
			var arrows := StartDraw.arrow_rects(rows[i]["at"], _choice_width(rows[i]["value"], 15), 15, row.size.y)
			out.append(MenuCursor.target("bot_%d" % i, arrows[0], -1))
			out.append(MenuCursor.target("bot_%d" % i, arrows[1], 1))
		out.append(MenuCursor.target("bot_%d" % i, row))
	var halves := StartDraw.halves(_bots_bar())
	out.append(MenuCursor.target("bots_add", halves[0][0]))
	out.append(MenuCursor.target("bots_remove", halves[1][0]))
	var hazards := _hazards_at()
	if _can_change():
		var arrows := StartDraw.arrow_rects(hazards["at"], hazards["width"], HAZARDS_SIZE, height)
		out.append(MenuCursor.target("hazards", arrows[0], -1))
		out.append(MenuCursor.target("hazards", arrows[1], 1))
	out.append(MenuCursor.target("hazards", layout["hazards"]))
	for place: String in StartFocus.BOTTOM:
		out.append(MenuCursor.target(place, layout[place]))
	var to_canvas := get_global_transform()
	for each: Dictionary in out:
		each["rect"] = to_canvas * (each["rect"] as Rect2)
	return out


## Adds the targets of a choice at the top: its arrows, when the players here can change it, and the whole choice.
func _add_choice(out: Array, place: String, at: Vector2, value: String, size: int, height: float) -> void:
	var width := _choice_width(value, size)
	if _can_change():
		var arrows := StartDraw.arrow_rects(at, width, size, height)
		out.append(MenuCursor.target(place, arrows[0], -1))
		out.append(MenuCursor.target(place, arrows[1], 1))
	out.append(MenuCursor.target(place, Rect2(at.x, at.y - height / 2.0, width, height)))


func _draw_buttons() -> void:
	var size := 18
	for place: String in ["quit", "credits"]:
		var rect: Rect2 = layout[place]
		var name := "Quit" if place == "quit" else "Credits & licences"
		var colour := _colour_of(place, StartDraw.RAINBOW)
		_with_motes(place, rect, func() -> void: StartDraw.button(self, rect, name, size, colour, 2.2 if colour == StartDraw.GOLD else 1.6))
	_draw_start(layout["start"])
	var middle: float = layout["start"].get_center().y
	if notes.has("start"):
		StartDraw.right(self, Vector2(layout["start"].position.x - 14.0, middle), notes["start"], 14, StartDraw.NOTE)
	if notes.has("quit"):
		StartDraw.text(self, Vector2(layout["quit"].end.x + 14.0, middle), notes["quit"], 14, StartDraw.GOLD)


## Start is dim until every player is ready. Then it is a rainbow button, and the word Start is cut out of it, so the
## screen behind shows through the letters.
func _draw_start(start: Rect2) -> void:
	var ready := lobby.all_ready()
	var on := not players_on("start").is_empty()
	_with_motes("start", start, func() -> void:
		if ready:
			StartDraw.fill(self, start, StartDraw.RAINBOW)
			StartDraw.centred(self, start.get_center(), "Start", 22, StartDraw.CUT_OUT)
			if on:
				StartDraw.outline(self, start.grow(3.0), StartDraw.GOLD, 2.2, StartDraw.ROUND + 3.0)
		else:
			StartDraw.outline(self, start, StartDraw.GOLD if on else StartDraw.DIM, 2.2 if on else 1.6)
			StartDraw.centred(self, start.get_center(), "Start", 20, StartDraw.DIM))
