class_name SceneLayout
extends RefCounted
## Coordinates are in the 1152 × 648 picture, on the free floor in each painting.
## The corridor keeps paws off beds, chairs, shelves and the outside of doorframes.

const ROOMS := {
	"living": {"lane": Vector2(600, 745), "floor": Vector2(524, 534), "spawn": 650.0,
		"bed": 600.0, "food": 720.0, "window": 685.0, "door": 740.0, "owner": 645.0},
	"bedroom": {"lane": Vector2(145, 215), "floor": Vector2(508, 522), "spawn": 190.0,
		"bed": 190.0, "food": 200.0, "window": 150.0, "door": 210.0, "owner": 195.0},
	"petroom": {"lane": Vector2(450, 580), "floor": Vector2(516, 530), "spawn": 550.0,
		"bed": 580.0, "food": 475.0, "window": 510.0, "door": 575.0, "owner": 540.0},
	"study": {"lane": Vector2(370, 560), "floor": Vector2(514, 530), "spawn": 465.0,
		"bed": 400.0, "food": 540.0, "window": 380.0, "door": 555.0, "owner": 450.0},
	"balcony": {"lane": Vector2(450, 660), "floor": Vector2(518, 532), "spawn": 560.0,
		"bed": 470.0, "food": 650.0, "window": 505.0, "door": 660.0, "owner": 580.0},
	"garden": {"lane": Vector2(340, 730), "floor": Vector2(516, 533), "spawn": 490.0,
		"bed": 690.0, "food": 660.0, "window": 600.0, "door": 720.0, "owner": 460.0},
}
const PLACES := {
	"park": {"lane": Vector2(320, 820), "floor": Vector2(518, 533), "spawn": 555.0},
	"vet": {"lane": Vector2(330, 610), "floor": Vector2(516, 534), "spawn": 470.0},
	"store": {"lane": Vector2(450, 730), "floor": Vector2(518, 534), "spawn": 590.0},
	"cafe": {"lane": Vector2(450, 690), "floor": Vector2(518, 534), "spawn": 565.0},
	"beach": {"lane": Vector2(300, 830), "floor": Vector2(516, 534), "spawn": 550.0},
	"mountain": {"lane": Vector2(340, 800), "floor": Vector2(518, 534), "spawn": 565.0},
}

static func data(place: String, room: String = "") -> Dictionary:
	return ROOMS.get(room, ROOMS["living"]) if place == "home" else PLACES.get(place, PLACES["park"])

static func ground(layout: Dictionary, x: float) -> float:
	var lane: Vector2 = layout["lane"]
	var depth: Vector2 = layout["floor"]
	return lerpf(depth.x, depth.y, clampf(inverse_lerp(lane.x, lane.y, x), 0.0, 1.0))

static func anchor(layout: Dictionary, id: String) -> Vector2:
	var x := float(layout.get(id, layout["spawn"]))
	return Vector2(x, ground(layout, x))

static func action_anchor(aid: String) -> String:
	if aid in ["feed", "treat", "pill"]: return "food"
	if aid in ["nap", "massage"]: return "bed"
	if aid in ["balcony_watch", "balcony_night", "garden_night", "sunbath_home"]: return "window"
	if aid == "work": return "door"
	return "owner"
