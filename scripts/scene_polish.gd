extends CanvasLayer

# A persistent overlay that gently reveals each newly loaded scene.
# It does not pause the tree, alter timers, or intercept gameplay input.
const FADE_SECONDS: float = 0.30
const COVER_COLOR := Color("#182C25")

var cover: ColorRect
var fade_tween: Tween

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	cover = ColorRect.new()
	cover.name = "SceneFade"
	cover.color = COVER_COLOR
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.hide()
	get_tree().scene_changed.connect(reveal_scene)
	# Also cover the initial launch when the main scene is ready.
	call_deferred("reveal_scene")

func reveal_scene() -> void:
	if not is_instance_valid(cover):
		return
	if fade_tween != null and fade_tween.is_valid():
		fade_tween.kill()
	cover.show()
	cover.modulate.a = 1.0
	fade_tween = create_tween()
	fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_tween.set_trans(Tween.TRANS_QUAD)
	fade_tween.set_ease(Tween.EASE_OUT)
	fade_tween.tween_property(cover, "modulate:a", 0.0, FADE_SECONDS)
	fade_tween.tween_callback(cover.hide)
