## Añade las animaciones de ataque extraídas desde los GIF originales.
extends Node

@export_enum("goku", "naruto", "vegetto", "madara") var character_id: String = "goku"

const ANIMATIONS: Dictionary = {
	"goku": {
		"kamehameha": {"path": "kamehameha", "speed": 28.0},
		"ssj_kamehameha": {"path": "ssj_kamehameha", "speed": 28.0},
		"punch_2": {"path": "imported_animations/goku_punch_2", "speed": 12.0, "replace": true},
		"kick": {"path": "imported_animations/goku_kick", "speed": 12.0},
		"run": {"path": "imported_animations/goku_run", "speed": 10.0, "loop": true},
		"ssj_punch_2": {"path": "imported_animations/goku_ssj_punch_2", "speed": 12.0},
		"ssj_kick": {"path": "imported_animations/goku_ssj_kick", "speed": 12.0},
		"ssj_run": {"path": "imported_animations/goku_ssj_run", "speed": 10.0, "loop": true}
	},
	"naruto": {
		"punch_1": {"path": "punch_1", "speed": 12.0},
		# El GIF punch_2 contiene la capa del modo sabio. El segundo golpe
		# base reutiliza el puño original sin capa; se conserva el recurso importado.
		"punch_2": {"path": "attack", "speed": 12.0},
		"kick": {"path": "kick", "speed": 12.0}
	},
	"vegetto": {
		"ko": {"path": "imported_animations/vegetto_ko", "speed": 8.0},
		"run": {"path": "imported_animations/vegetto_run", "speed": 10.0, "loop": true}
	},
	"madara": {"run": {"path": "imported_animations/madara_run", "speed": 10.0, "loop": true}}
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
			if not definition.get("replace", false): continue
			frames.remove_animation(animation_name)
		var directory := "res://assets/sprites/%s" % definition.path if str(definition.path).begins_with("imported_animations/") else "res://assets/sprites/%s/%s" % [character_id, definition.path]
		var files: Array[String] = []
		var handle := DirAccess.open(directory)
		if not handle:
			push_warning("AttackAnimationImport: falta directorio %s." % directory)
			continue
		handle.list_dir_begin()
		var file := handle.get_next()
		while not file.is_empty():
			if not handle.current_is_dir() and file.get_extension().to_lower() == "png":
				var prefix: String = str(definition.get("prefix", ""))
				if prefix.is_empty() or file.begins_with(prefix):
					files.append(file)
			file = handle.get_next()
		handle.list_dir_end()
		files.sort()
		if files.is_empty():
			push_warning("AttackAnimationImport: no hay fotogramas PNG en %s." % directory)
			continue
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, definition.speed)
		frames.set_animation_loop(animation_name, bool(definition.get("loop", false)))
		for path in files:
			var texture := load(directory.path_join(path)) as Texture2D
			if texture:
				frames.add_frame(animation_name, texture)
