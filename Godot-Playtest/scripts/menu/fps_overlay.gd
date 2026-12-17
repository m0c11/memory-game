extends CanvasLayer
## Shared by every chapter. UI is authored in fps_overlay.tscn.
@onready var counter: Label = $HUD/Panel/FPS
func _on_refresh_timeout() -> void:
	counter.text = "FPS: %d" % Engine.get_frames_per_second()
