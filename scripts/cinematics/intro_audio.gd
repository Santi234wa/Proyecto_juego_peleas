extends Node
## Original short arcade sounds. Owned by the intro; never uses global playback.
var cues: Dictionary = {}
func _ready() -> void:
	for id in ["wake","panel","clash","logo"]:
		cues[id] = _make_sound(id)
func play_cue(id: String) -> void:
	var player := AudioStreamPlayer.new()
	player.bus = "SFX"
	player.volume_db = -15.0
	player.stream = cues[id]
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
func stop_all() -> void:
	for child in get_children():
		if child is AudioStreamPlayer: child.stop()
func _make_sound(id: String) -> AudioStreamWAV:
	var length := 0.65 if id in ["logo","clash"] else 0.24
	var count := int(22050*length)
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	var phase := 0.0
	for i in range(count):
		var p := float(i)/count
		var frequency := lerpf(210.0,58.0,p) if id in ["logo","clash"] else lerpf(160.0,640.0,p)
		phase += TAU*frequency/22050.0
		var noise := rng.randf_range(-1,1)
		var wave := sin(phase)*0.6+sin(phase*0.5)*0.2+noise*(0.3 if id=="clash" else 0.09)
		var envelope := minf(1.0,p*70)*pow(1-p,2)
		bytes.encode_s16(i*2,int(clampf(wave*envelope,-1,1)*24000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = bytes
	return stream
