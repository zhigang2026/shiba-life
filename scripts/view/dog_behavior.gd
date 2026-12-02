class_name DogBehavior
extends RefCounted
## Ambient choices change appearance only: they never settle a game action.
static func can_run(age: float, energy: float, unwell: bool, fragile: bool) -> bool:
	return age < 10.0 and energy >= 0.60 and not unwell and not fragile

static func weights(age: float, energy: float, unwell: bool, context: Dictionary) -> Dictionary:
	var old := age >= 10.0
	var tired := energy < 0.30 or unwell
	var w := {"stand": 1.5, "sit": 2.0, "lie": 2.0, "sleep": 0.6, "explore": 3.8 if age < 2 else 1.5, "owner": 1.0, "window": 0.3}
	if old:
		w["explore"] = 0.45
		w["lie"] = 4.0
		w["sleep"] = 2.4
	if tired:
		w["explore"] = 0.08
		w["lie"] = 6.0
		w["sleep"] = 7.0
	w["owner"] += maxf(float(context.get("attach", 0.0)), 0.0) / 22.0
	if float(context.get("attach", 0.0)) < -25: w["owner"] *= 0.35
	if not tired and age < 13 and (float(context.get("social", 0.0)) > 10 or float(context.get("bond", 0)) > 220): w["belly"] = 0.7
	var quirk := String(context.get("quirk", ""))
	if quirk == "sunny" and int(context.get("period", 0)) < 2: w["window"] = 4.0
	if quirk == "glutton": w["food"] = 2.0
	if quirk == "socks" and not tired: w["sock"] = 1.6
	if quirk == "digger" and context.get("room", "") == "garden" and not tired: w["dig"] = 2.0
	if not context.get("learned", []).is_empty() and not tired: w["practice"] = 0.8
	if context.get("night", false):
		w["sleep"] *= 1.8
		w["explore"] *= 0.4
	return w

static func choose(weights: Dictionary, roll: float) -> String:
	var total := 0.0
	for value in weights.values(): total += float(value)
	var at := clampf(roll, 0.0, 0.999999) * total
	for key in weights:
		at -= float(weights[key])
		if at <= 0: return key
	return "sit"

static func rise_seconds(age: float, unwell: bool) -> float:
	return (0.70 if age >= 10.0 else (0.30 if age >= 2.0 else 0.12)) + (0.35 if unwell else 0.0)
