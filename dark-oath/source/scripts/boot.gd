extends Control
func _ready() -> void:
	Session.go.call_deferred(Session.TITLE)
