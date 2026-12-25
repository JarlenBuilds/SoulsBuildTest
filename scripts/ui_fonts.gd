## UIFonts — the four picked OFL fonts (Jarlen-approved set, research in
## references/fonts-research.md). TTFs + licenses live in references/fonts/.
## Roles: Cinzel = caps/menus, Cinzel Decorative = logotype, GFS Didot =
## real Greek inscriptions, Cormorant = body text.
## No class_name on purpose: preloaded from ui_style.gd so headless runs
## never depend on the editor global class cache.
extends RefCounted

const CINZEL: Font = preload("res://references/fonts/Cinzel-Bold.ttf")
const LOGOTYPE: Font = preload("res://references/fonts/CinzelDecorative-Bold.ttf")
const GREEK: Font = preload("res://references/fonts/GFSDidot-Regular.ttf")
const BODY: Font = preload("res://references/fonts/Cormorant-Medium.ttf")


## Build (once per process) the project-wide UI Theme: Cormorant is the
## default font for every Control, Cinzel rides all Buttons, so the whole
## HUD + panels pick the family up without touching each call site.
static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = BODY
	t.default_font_size = 16
	t.set_font("Button", "", CINZEL)
	t.set_font("Label", "", BODY)
	t.set_font("CheckBox", "", CINZEL)
	t.set_meta("rylm_fonts", true)
	return t


static var _cached_theme: Theme = null


## Install the Rylm theme on the root Window. Idempotent. NOTE: theme
## propagation STOPS at CanvasLayer boundaries (Controls inside a
## CanvasLayer are not the Window's Control children), so each UI root
## Control under a CanvasLayer must ALSO get apply_theme().
static func install_default_theme() -> void:
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return
	var win: Window = (loop as SceneTree).root
	if win == null:
		return
	if win.theme == null or not win.theme.has_meta("rylm_fonts"):
		win.theme = shared_theme()


## The shared, cached Theme (Cormorant default + Cinzel buttons).
static func shared_theme() -> Theme:
	if _cached_theme == null:
		_cached_theme = build_theme()
	return _cached_theme


## Explicit theme on a root Control of a CanvasLayer UI (title roots,
## pause panel, inventory root) — this is how Controls in CanvasLayers
## pick the fonts up.
static func apply_theme(ctrl: Control) -> void:
	install_default_theme()
	ctrl.theme = shared_theme()


## Explicit per-control font override (headers, logotype, Greek).
static func apply(ctrl: Control, font: Font) -> void:
	ctrl.add_theme_font_override("font", font)
