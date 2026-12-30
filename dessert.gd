extends Control

const CONE := preload("res://wafflecone.png")
const CUP := preload("res://icecreamcup.png")
const SCOOP_TEXTURES := {
	"Chocolate": preload("res://chocolate.png"),
	"Vanilla": preload("res://vanilla.png"),
	"Blueberry": preload("res://blueberry.png"),
	"Strawberry": preload("res://strawberry.png"),
	"Pistachio": preload("res://pistachio.png"),
	"Mango": preload("res://mango.png"),
}
const SCOOP_SHADOW := preload("res://scoops/scoop_shadow.tres")
const SPRINKLES := preload("res://sprinkle.png")
const CHERRY := preload("res://cherry.png")
const CHOCOLATE_DRIZZLE := preload("res://chocdrizzle.png")
const CARAMEL_DRIZZLE := preload("res://caramdrizzle.png")
# Trim the transparent margins at draw time and keep the source images intact.
const SCOOP_REGION := Rect2(166, 362, 916, 594)
const SPRINKLES_REGION := Rect2(71, 263, 1087, 662)
const CHERRY_REGION := Rect2(371, 258, 553, 746)
const DRIZZLE_REGION := Rect2(320, 382, 649, 508)
const UPPER_SCOOP_SCALE := 0.92
const SCOOP_OVERLAP := 0.27
const EXTRA_SCOOP_OVERLAP_PIXELS := 40.0
const DESSERT_CENTER_X := 254.0
const PREVIEW_SCALE := Vector2(1.24, 1.24)
const ART_BASELINE := Vector2(DESSERT_CENTER_X, 464.0)
const PREVIEW_BASELINE := Vector2(DESSERT_CENTER_X, 609.0)
const PREVIEW_OFFSET := PREVIEW_BASELINE - ART_BASELINE * PREVIEW_SCALE

var base := ""
var scoops: Array[String] = []
var toppings: Array[String] = []
var landing_offset := 0.0
var landing_animation: Tween


func set_dessert(chosen: String, flavors: Array[String], applied_toppings: Array[String]) -> void:
	base = chosen
	if flavors.size() < scoops.size() and landing_animation:
		landing_animation.kill()
		landing_offset = 0.0
	scoops = flavors.duplicate()
	toppings = applied_toppings.duplicate()
	queue_redraw()


func get_landing_point(chosen: String, scoop_index: int) -> Vector2:
	return position + PREVIEW_OFFSET + _scoop_rect(chosen, scoop_index).get_center() * PREVIEW_SCALE


func animate_landing() -> void:
	if landing_animation:
		landing_animation.kill()
	_set_landing_offset(-14.0)
	landing_animation = create_tween()
	landing_animation.tween_method(_set_landing_offset, -14.0, 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _set_landing_offset(offset: float) -> void:
	landing_offset = offset
	queue_redraw()


func _draw() -> void:
	if base.is_empty():
		return
	draw_set_transform(PREVIEW_OFFSET, 0.0, PREVIEW_SCALE)
	var is_cup := base == "Cup"
	var frame := Rect2(Vector2(72, 184 if is_cup else 136), Vector2(365, 365))
	draw_texture_rect(CUP if is_cup else CONE, frame, false)

	var top := Rect2()
	for index in scoops.size():
		var target := _scoop_rect(base, index)
		var shadow := Rect2(
			Vector2(target.position.x + target.size.x * 0.12, target.end.y - target.size.y * 0.09),
			target.size * Vector2(0.76, 0.20)
		)
		draw_texture_rect(SCOOP_SHADOW, shadow, false)
		if index == scoops.size() - 1:
			target.position.y += landing_offset
			top = target
		draw_texture_rect_region(SCOOP_TEXTURES[scoops[index]], target, SCOOP_REGION)

	if not scoops.is_empty():
		_draw_toppings(top)


func _draw_toppings(top: Rect2) -> void:
	var chocolate := toppings.has("ChocolateDrizzle")
	var caramel := toppings.has("CaramelDrizzle")
	if chocolate:
		_draw_drizzle(CHOCOLATE_DRIZZLE, top, 0.0)
	if caramel:
		_draw_drizzle(CARAMEL_DRIZZLE, top, 0.05 if chocolate else 0.0)
	if toppings.has("Sprinkles"):
		var width := top.size.x * 0.77
		var height := width * SPRINKLES_REGION.size.y / SPRINKLES_REGION.size.x
		var topping := Rect2(DESSERT_CENTER_X - width * 0.5, top.position.y + top.size.y * 0.2, width, height)
		draw_texture_rect_region(SPRINKLES, topping, SPRINKLES_REGION)
	if toppings.has("Cherry"):
		var width := top.size.x * 0.24
		var height := width * CHERRY_REGION.size.y / CHERRY_REGION.size.x
		var cherry := Rect2(DESSERT_CENTER_X - width * 0.45, top.position.y - height * 0.65, width, height)
		draw_texture_rect_region(CHERRY, cherry, CHERRY_REGION)


func _draw_drizzle(texture: Texture2D, top: Rect2, offset: float) -> void:
	var size := top.size * Vector2(0.80, 0.86)
	var position := top.position + top.size * Vector2(0.12 + offset, 0.13)
	var target := Rect2(position, size)
	draw_texture_rect_region(texture, target, DRIZZLE_REGION)


func _scoop_rect(chosen: String, index: int) -> Rect2:
	var is_cup := chosen == "Cup"
	var width := 168.0 if is_cup else 152.0
	var height := width * SCOOP_REGION.size.y / SCOOP_REGION.size.x
	var bottom := 334.0 if is_cup else 209.0
	for layer in range(index):
		bottom -= height
		width *= UPPER_SCOOP_SCALE
		height *= UPPER_SCOOP_SCALE
		bottom += height * SCOOP_OVERLAP + EXTRA_SCOOP_OVERLAP_PIXELS / PREVIEW_SCALE.y
	return Rect2(DESSERT_CENTER_X - width * 0.5, bottom - height, width, height)
