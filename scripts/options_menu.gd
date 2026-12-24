## OptionsMenu — the ESC menu. The game keeps running (no pause);
## 'Exit' quits, 'Inventory' opens the inventory UI.
class_name OptionsMenu
extends CanvasLayer

signal exit_requested
signal inventory_requested

const GOLD := Color(0.80, 0.70, 0.44)
const PALE := Color(0.92, 0.90, 0.82)

var panel: PanelContainer
var state := "closed"


func _ready() -> void:
	layer = 25
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = 60.0
	panel.offset_top = 180.0
	panel.offset_right = 360.0
	panel.offset_bottom = 420.0
	panel.visible = false
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var title := Label.new()
	title.text = "OPTIONS"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", GOLD)
	v.add_child(title)
	for entry in ["Exit", "Inventory"]:
		var b := _button(entry)
		b.pressed.connect(_on_entry.bind(entry))
		v.add_child(b)


func _on_entry(entry: String) -> void:
	match entry:
		"Exit":
			exit_requested.emit()
		"Inventory":
			inventory_requested.emit()


func open() -> void:
	state = "open"
	panel.visible = true


func close() -> void:
	state = "closed"
	panel.visible = false


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", PALE)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_focus_color", GOLD)
	return b


func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.09, 0.9)
	sb.border_color = Color(0.80, 0.70, 0.44, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 22.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	return sb
