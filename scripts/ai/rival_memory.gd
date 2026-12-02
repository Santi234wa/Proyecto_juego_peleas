extends RefCounted

# Recent committed actions carry more weight, so switching tactics works.
const ACTIONS := ["Attack", "Blocking", "Special", "Jump"]
var active := false
var matches := 0
var habits := {}

func start(completed: int, previous: Dictionary) -> void:
	matches = maxi(0, completed)
	for action in ACTIONS:
		habits[action] = clampf(float(previous.get(action, 0.0)), 0, 1)
	active = true

func observe(action: String) -> void:
	if not active or action not in ACTIONS:
		return
	for habit in ACTIONS:
		habits[habit] = lerpf(habits[habit], 1.0 if action == habit else 0.0, 0.10)

func experience() -> float:
	return float(matches) / (matches + 5.0) if active else 0.0

func tendency(action: String) -> float:
	return float(habits.get(action, 0.0)) if active else 0.0

func complete_match() -> void:
	matches += 1
	active = false
