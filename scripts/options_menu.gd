## OptionsMenu — the ESC menu. The game keeps running (no pause);
## 'Exit' quits, 'Inventory' opens the inventory UI.
class_name OptionsMenu
extends CanvasLayer

signal exit_requested
signal inventory_requested

const UIStyle := preload("res://scripts/ui_style.gd")
const GOLD := UIStyle.GOLD
const PALE := UIStyle.PALE

var panel: PanelContainer
var panel_ready_backdrop: ColorRect
var frame: ColorRect
var state := "closed"


func _ready() -> void:
	layer = 25
	UIStyle.UIFonts.install_default_theme()
	# The trimmed A3 gilded border on every in-game UI surface.
	frame = UIStyle.gilt_frame()
	frame.visible = false
	add_child(frame)
	panel = PanelContainer.new()
	UIStyle.apply_theme(panel)
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel_ready_backdrop = UIStyle.backdrop()
	panel.add_child(panel_ready_backdrop)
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
	panel.add_child(UIStyle.inset())
	panel.get_child(1).add_child(v)
	var title := UIStyle.header("OPTIONS", 24)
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
	frame.visible = true
	panel.visible = true


func close() -> void:
	state = "closed"
	frame.visible = false
	panel.visible = false


func _button(text: String) -> Button:
	return UIStyle.menu_button(text, 18, false)


