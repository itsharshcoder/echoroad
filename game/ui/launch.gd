extends Control

const COAST := preload("res://assets/coast.svg")
const CREAM := Color("#fff4d8")
const SUN := Color("#ffc04f")
const SEA := Color("#0b3341")
var passed: bool = false

func _ready() -> void:
	TranslationServer.set_locale("en")

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		confirm_touch()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		confirm_touch()

func confirm_touch() -> void:
	if not passed:
		passed = true
		queue_redraw()

func _draw() -> void:
	# Scale the art and its type together. The central safe frame survives
	# both wide phone screens and 4:3 tablets without stretching the art.
	var ratio: float = minf(size.x / 1280.0, size.y / 720.0)
	var origin := (size - Vector2(1280, 720) * ratio) * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	draw_set_transform(origin, 0.0, Vector2.ONE * ratio)
	draw_texture_rect(COAST, Rect2(-400, -160, 2080, 1040), false)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(98, 133), tr("CHECK"), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, SUN)
	var title_font := FontVariation.new()
	title_font.base_font = font
	title_font.variation_embolden = 1.35
	title_font.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.17, 1), Vector2.ZERO)
	draw_string(title_font, Vector2(107, 268), tr("TITLE_TOP"), HORIZONTAL_ALIGNMENT_LEFT, -1, 139, CREAM)
	draw_string(title_font, Vector2(89, 386), tr("TITLE_BASE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 139, SUN)
	draw_rect(Rect2(101, 483, 344, 78), Color("#81e8bd") if passed else CREAM)
	draw_string(font, Vector2(101, 532), tr("TEST_OK" if passed else "TEST_TAP"), HORIZONTAL_ALIGNMENT_CENTER, 344, 28, SEA)
	draw_string(font, Vector2(101, 605), tr("TEST_NOTE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CREAM)
