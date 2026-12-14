class_name Pilot
extends Node
## A pilot tells one ship what to do. A player is a pilot, and a bot is a pilot.


func read(_ship: Ship) -> ShipCommand:
	return ShipCommand.new()
