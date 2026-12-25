class_name AddressField
extends RefCounted
## The host's address that a player types on Join online, in a build without Steam: an address such as 192.168.1.20,
## or a name such as my-pc.local. A port can follow a colon, such as 192.168.1.20:5000, for a host that does not use
## port 41960. See Intro.
##
## The address stays only while the game runs. The game never saves it.

## The characters that an address can have. Capitals become small letters.
const CHARACTERS := "0123456789abcdefghijklmnopqrstuvwxyz.-:"
## The most characters.
const MOST := 60

var text := ""


## Adds the characters of words that an address can have, and drops the rest, such as spaces. A pasted address comes
## in whole. Returns true when the text changed.
func add(words: String) -> bool:
	var before := text
	for character in words.to_lower():
		if character in CHARACTERS and text.length() < MOST:
			text += character
	return text != before


## Takes away the last character. Returns true when there was one.
func delete() -> bool:
	if text.is_empty():
		return false
	text = text.left(-1)
	return true


## The host's address, without the port.
func address() -> String:
	return text.get_slice(":", 0)


## The host's port: the number after the colon, or EnetConnection.PORT with no colon. 0 when the text after the colon
## is not a port from 1 to 65535, or when the text has more than one colon.
func port() -> int:
	if not ":" in text:
		return EnetConnection.PORT
	var number := text.get_slice(":", 1)
	if text.count(":") > 1 or not number.is_valid_int() or number.to_int() < 1 or number.to_int() > 65535:
		return 0
	return number.to_int()


## True when the text is an address to join: it has an address, and a port when it has a colon.
func is_complete() -> bool:
	return address() != "" and port() != 0
