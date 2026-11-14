## Añade las animaciones de ataque extraídas desde los GIF originales.
extends Node

@export_enum("goku", "naruto") var character_id: String = "goku"

const ANIMATIONS: Dictionary = {
	"goku": {"punch_1": {"path": "punch_1", "speed": 12.0}},
	"naruto": {
		"punch_1": {"path": "punch_1", "speed": 12.0},
		# El GIF punch_2 contiene la capa del modo sabio. El segundo golpe
		# base reutiliza el puño original sin capa; se conserva el recurso importado.
		"punch_2": {"path": "attack", "speed": 12.0},
		"kick": {"path": "kick", "speed": 12.0}
	}
}

func _ready() -> void:
	var fighter := get_parent()
	var sprite := fighter.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if not sprite or not sprite.sprite_frames:
		push_warning("AttackAnimationImport: falta AnimatedSprite2D para %s." % character_id)
		return
	var frames := sprite.sprite_frames
	var definitions: Dictionary = ANIMATIONS.get(character_id, {})
	for animation_name in definitions:
		var definition: Dictionary = definitions[animation_name]
		if frames.has_animation(animation_name):
			continue
		var directory := "res://assets/sprites/%s/%s" % [character_id, definition.path]
		var files: Array[String] = []
		var handle := DirAccess.open(directory)
		if not handle:
			push_warning("AttackAnimationImport: falta directorio %s." % directory)
			continue
		handle.list_dir_begin()
		var file := handle.get_next()
		while not file.is_empty():
			if not handle.current_is_dir() and file.get_extension().to_lower() == "png":
				files.append(file)
			file = handle.get_next()
		handle.list_dir_end()
		files.sort()
		if files.is_empty():
			push_warning("AttackAnimationImport: no hay fotogramas PNG en %s." % directory)
			continue
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, definition.speed)
		frames.set_animation_loop(animation_name, false)
		for path in files:
			var texture := load(directory.path_join(path)) as Texture2D
			if texture:
				frames.add_frame(animation_name, texture)
