extends Node
## 24-second Budokai Tenkaichi 3 inspired anime rock opening soundtrack & crisp stereo SFX.
## Self-contained and cached once across runs.

const SAMPLE_RATE := 22050
const TRACK_DURATION := 24.0
const CUE_IDS := ["wake", "panel", "slash", "vanish", "clash", "charge", "climax", "radar", "logo", "menu"]

static var _cache: Dictionary = {}

func _ready() -> void:
	_ensure_cached()
	var music := AudioStreamPlayer.new()
	music.name = "OpeningTheme"
	music.bus = "Music"
	music.volume_db = -9.5
	music.stream = _cache["bgm"]
	add_child(music)
	music.play()

func play_cue(id: String) -> void:
	var key := id if _cache.has(id) else "panel"
	var player := AudioStreamPlayer.new()
	player.bus = "SFX"
	player.volume_db = -6.5 if key in ["climax", "logo", "clash"] else (-10.0 if key == "menu" else -9.0)
	player.stream = _cache[key]
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func stop_all() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()

static func _ensure_cached() -> void:
	if _cache.has("bgm"):
		return
	for id in CUE_IDS:
		_cache[id] = _build_cue(id)
	_cache["bgm"] = _build_bgm()

static func _encode_stereo(left: PackedFloat32Array, right: PackedFloat32Array) -> AudioStreamWAV:
	var n := left.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 4)
	for i in range(n):
		var lv := int(clampf(left[i], -1.0, 1.0) * 30000.0)
		var rv := int(clampf(right[i], -1.0, 1.0) * 30000.0)
		var off := i * 4
		bytes.encode_s16(off, lv)
		bytes.encode_s16(off + 2, rv)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.stereo = true
	stream.mix_rate = SAMPLE_RATE
	stream.data = bytes
	return stream

static func _build_cue(id: String) -> AudioStreamWAV:
	var dur := 0.28
	match id:
		"wake": dur = 0.55
		"panel": dur = 0.24
		"slash": dur = 0.30
		"vanish": dur = 0.22
		"charge": dur = 0.68
		"clash": dur = 0.62
		"climax": dur = 1.05
		"radar": dur = 0.34
		"menu": dur = 0.45
		"logo": dur = 1.30
	var n := int(SAMPLE_RATE * dur)
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	left.resize(n)
	right.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 409 + id.hash()
	var ph_a := 0.0
	var ph_b := 0.0
	var ph_c := 0.0
	var prev_noise := 0.0
	for i in range(n):
		var p := float(i) / float(n)
		var env := minf(1.0, p * 55.0) * pow(1.0 - p, 1.65)
		var wn := rng.randf_range(-1.0, 1.0)
		var lp_noise := lerpf(prev_noise, wn, 0.28)
		prev_noise = lp_noise
		var l_sig := 0.0
		var r_sig := 0.0
		match id:
			"wake":
				var freq := lerpf(64.0, 240.0, pow(p, 0.6))
				ph_a += TAU * freq / float(SAMPLE_RATE)
				ph_b += TAU * (freq * 1.498) / float(SAMPLE_RATE)
				var s := tanh((sin(ph_a) + 0.5 * sin(ph_b)) * 1.8) * 0.50 + lp_noise * 0.32
				l_sig = s * env
				r_sig = (s * 0.92 + sin(ph_b * 1.01) * 0.14) * env
			"vanish":
				# Classic DBZ instant-transmission snap + high-frequency zip!
				var freq := lerpf(1650.0, 420.0, pow(p, 0.4))
				ph_a += TAU * freq / float(SAMPLE_RATE)
				var z := (sin(ph_a) * 0.45 + wn * 0.45) * exp(-p * 11.0)
				l_sig = z * 0.9
				r_sig = z * 1.0
			"radar":
				# Twin Dragon Radar ping (biiip-bip!)
				var ping1 := sin(float(i) * TAU * 1567.98 / float(SAMPLE_RATE)) * exp(-p * 12.0) * 0.48
				var ping2 := sin(float(i) * TAU * 2093.00 / float(SAMPLE_RATE)) * exp(-maxf(0.0, p - 0.35) * 14.0) * (0.42 if p >= 0.35 else 0.0)
				l_sig = (ping1 + ping2) * 0.85
				r_sig = (ping1 + ping2) * 1.05
			"menu":
				# Soft shimmering air-glide chime into the main menu
				var shimmer_freq := lerpf(523.25, 1046.50, p)
				ph_a += TAU * shimmer_freq / float(SAMPLE_RATE)
				var s := (sin(ph_a) * 0.45 + sin(ph_a * 1.5) * 0.25 + lp_noise * 0.22) * sin(p * PI)
				l_sig = s * 0.68
				r_sig = s * 0.78
			"panel", "slash":
				var f0 := 980.0 if id == "slash" else 640.0
				var f1 := 145.0 if id == "slash" else 110.0
				var freq := lerpf(f0, f1, pow(p, 0.55))
				ph_a += TAU * freq / float(SAMPLE_RATE)
				var swoop := sin(ph_a) * 0.35 + (wn - lp_noise * 0.5) * 0.65
				var pan := p if id == "slash" else 1.0 - p
				l_sig = swoop * env * (1.15 - pan * 0.55)
				r_sig = swoop * env * (0.60 + pan * 0.55)
			"charge":
				var freq := lerpf(155.0, 920.0, p * p)
				ph_a += TAU * freq / float(SAMPLE_RATE)
				ph_b += TAU * (freq * 1.006) / float(SAMPLE_RATE)
				var rise := sin(p * PI) * minf(1.0, p * 12.0)
				l_sig = (sin(ph_a) * 0.55 + sin(ph_a * 2.0) * 0.25 + lp_noise * 0.22) * rise * 0.72
				r_sig = (sin(ph_b) * 0.55 + sin(ph_b * 2.0) * 0.25 + lp_noise * 0.22) * rise * 0.72
			"clash", "climax":
				var sub_f := lerpf(150.0 if id == "climax" else 125.0, 36.0, pow(p, 0.42))
				ph_a += TAU * sub_f / float(SAMPLE_RATE)
				ph_b += TAU * (lerpf(540.0, 175.0, p)) / float(SAMPLE_RATE)
				var crack := wn * exp(-p * 17.0) * 0.78 + lp_noise * exp(-p * 4.5) * 0.40
				var punch := tanh(sin(ph_a) * 2.5) * exp(-p * 6.0) * 0.88
				var ring := sin(ph_b) * exp(-p * 8.5) * 0.28
				var base := clampf(punch + crack + ring, -1.0, 1.0)
				l_sig = base * 0.92 + ring * 0.14
				r_sig = base * 0.92 - ring * 0.14
			"logo":
				var boom_f := lerpf(118.0, 42.0, pow(p, 0.36))
				ph_a += TAU * boom_f / float(SAMPLE_RATE)
				ph_b += TAU * 329.63 / float(SAMPLE_RATE)
				ph_c += TAU * 493.88 / float(SAMPLE_RATE)
				var ph_d := float(i) * TAU * 659.25 / float(SAMPLE_RATE)
				var ph_e := float(i) * TAU * 830.61 / float(SAMPLE_RATE)
				var boom := tanh(sin(ph_a) * 2.2) * exp(-p * 5.0) * 0.85
				var shimmer := (sin(ph_b) + sin(ph_c) * 0.8 + sin(ph_d) * 0.68 + sin(ph_e) * 0.48) * 0.24 * exp(-p * 2.1)
				var crash := wn * exp(-p * 5.5) * 0.28
				l_sig = boom + shimmer * 1.05 + crash * 0.9
				r_sig = boom + shimmer * 0.92 + crash * 1.05
		left[i] = clampf(l_sig, -1.0, 1.0)
		right[i] = clampf(r_sig, -1.0, 1.0)
	return _encode_stereo(left, right)

static func _build_bgm() -> AudioStreamWAV:
	# 160 BPM exact: 1 beat = 0.375s, 1 bar = 1.50s -> 16 bars = 24.00s!
	var n := int(SAMPLE_RATE * TRACK_DURATION)
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	left.resize(n)
	right.resize(n)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2027

	# 16 bars (32 half-bar harmonic steps) in E minor -> E major heroic title resolution
	var bass_roots := [
		82.41, 82.41,   # Bar 0 (0.0-1.5): E2 atmospheric tension
		82.41, 98.00,   # Bar 1 (1.5-3.0): E2 -> G2 orb ignition!
		110.00, 123.47, # Bar 2 (3.0-4.5): A2 -> B2 ascent into stare-down
		82.41, 82.41,   # Bar 3 (4.5-6.0): Half-time Valle del Fin stare-down -> Z-vanish!
		82.41, 98.00,   # Bar 4 (6.0-7.5): BT3 MAIN RIFF! Goku vs Naruto
		110.00, 123.47, # Bar 5 (7.5-9.0): Aerial combo & Rasenshuriken
		92.50, 110.00,  # Bar 6 (9.0-10.5): F#2 -> A2 SSJ transformation lift!
		73.42, 65.41,   # Bar 7 (10.5-12.0): D2 -> C2 Madara eclipse shift
		98.00, 110.00,  # Bar 8 (12.0-13.5): G2 -> A2 Vegetto counter combo
		123.47, 130.81, # Bar 9 (13.5-15.0): B2 -> C3 climax charge into Beam Struggle!
		82.41, 98.00,   # Bar 10 (15.0-16.5): E2 -> G2 Beam Struggle overdrive
		110.00, 123.47, # Bar 11 (16.5-18.0): A2 -> B2 Supernova climax shatter!
		65.41, 73.42,   # Bar 12 (18.0-19.5): C2 -> D2 Shenlong emergence awe
		82.41, 98.00,   # Bar 13 (19.5-21.0): E2 -> G2 into Title Slam!
		164.81, 146.83, # Bar 14 (21.0-22.5): E3 -> D3 Title Heroic Fanfare
		130.81, 164.81  # Bar 15 (22.5-24.0): C3 -> E3 ringing resolution
	]

	var bar_melodies := [
		[0.0, 0.0, 659.25, 0.0, 987.77, 0.0, 1318.51, 0.0],                # Bar 0: mysterious chimes
		[329.63, 493.88, 659.25, 783.99, 987.77, 1174.66, 1318.51, 987.77], # Bar 1: Dragon Ball ignites!
		[880.00, 987.77, 1174.66, 987.77, 1318.51, 1479.98, 1318.51, 987.77], # Bar 2: Ascent
		[659.25, 0.0, 0.0, 0.0, 783.99, 0.0, 987.77, 1318.51],             # Bar 3: Calm before storm
		[659.25, 783.99, 739.99, 659.25, 587.33, 659.25, 783.99, 987.77],  # Bar 4: Main BT3 Riff
		[880.00, 783.99, 739.99, 659.25, 783.99, 880.00, 987.77, 1174.66], # Bar 5: Aerial combo!
		[739.99, 880.00, 987.77, 1108.73, 987.77, 1108.73, 1318.51, 1479.98], # Bar 6: SSJ Awakening
		[587.33, 659.25, 698.46, 587.33, 523.25, 587.33, 659.25, 783.99],  # Bar 7: Madara darkness
		[783.99, 880.00, 987.77, 1174.66, 1046.50, 987.77, 880.00, 987.77], # Bar 8: Vegetto counter
		[987.77, 1046.50, 1174.66, 1318.51, 1479.98, 1318.51, 1479.98, 1567.98], # Bar 9: Singularity
		[1318.51, 1174.66, 1046.50, 1174.66, 1318.51, 1479.98, 1567.98, 1318.51], # Bar 10: Beam Struggle!
		[1479.98, 1318.51, 1174.66, 1318.51, 1567.98, 1760.00, 1975.53, 1567.98], # Bar 11: Overdrive Peak!
		[523.25, 0.0, 587.33, 0.0, 659.25, 0.0, 783.99, 0.0],              # Bar 12: Shenlong rises
		[880.00, 0.0, 987.77, 0.0, 1174.66, 1318.51, 1479.98, 0.0],        # Bar 13: Title buildup
		[1318.51, 1318.51, 1244.51, 1318.51, 1479.98, 1318.51, 1174.66, 987.77], # Bar 14: Title Fanfare
		[1046.50, 1174.66, 1318.51, 1318.51, 1318.51, 1318.51, 0.0, 0.0]   # Bar 15: Ring out
	]

	var beat_rate := 160.0 / 60.0 # exact 2.66667 beats/sec
	var ph_bass := 0.0
	var ph_gtr1 := 0.0
	var ph_gtr2 := 0.0
	var ph_lead1 := 0.0
	var ph_lead2 := 0.0
	var prev_wn := 0.0

	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var beat := t * beat_rate
		var bar := mini(15, int(beat / 4.0))
		var step2 := mini(31, int(beat * 0.5))
		var step8 := int(beat * 2.0) % 8
		var eigth_f := fposmod(beat * 2.0, 1.0)
		var beat_f := fposmod(beat, 1.0)
		var quarter := int(beat)

		var root := float(bass_roots[step2])
		ph_bass += TAU * root / float(SAMPLE_RATE)
		ph_gtr1 += TAU * (root * 2.0) / float(SAMPLE_RATE)
		ph_gtr2 += TAU * (root * 2.996) / float(SAMPLE_RATE)

		var calm := (t < 1.45) or (t >= 4.20 and t < 5.38) or (t >= 18.00 and t < 20.55)
		var chug_env := exp(-eigth_f * (5.0 if calm else 3.2))
		var bass := (sin(ph_bass) * 0.72 + sin(ph_bass * 2.0) * 0.25) * chug_env * (0.24 if calm else 0.44)
		var raw_gtr := sin(ph_gtr1) + 0.68 * sin(ph_gtr2) + 0.35 * sin(ph_gtr1 * 2.0)
		var gtr_drive := tanh(raw_gtr * (1.4 if calm else 2.95)) * chug_env * (0.10 if calm else 0.25)

		var lf := float(bar_melodies[bar][step8])
		var lead_l := 0.0
		var lead_r := 0.0
		if lf > 1.0:
			ph_lead1 += TAU * lf / float(SAMPLE_RATE)
			ph_lead2 += TAU * (lf * 1.0055) / float(SAMPLE_RATE)
			var l_env := minf(1.0, eigth_f * 26.0) * exp(-eigth_f * (1.2 if calm else 1.7))
			var s1 := tanh((sin(ph_lead1) + 0.42 * sin(ph_lead1 * 2.0) + 0.18 * sin(ph_lead1 * 3.0)) * (1.1 if calm else 1.45))
			var s2 := tanh((sin(ph_lead2) + 0.42 * sin(ph_lead2 * 2.0) + 0.18 * sin(ph_lead2 * 3.0)) * (1.1 if calm else 1.45))
			lead_l = (s1 * 0.72 + s2 * 0.28) * l_env * (0.18 if calm else 0.27)
			lead_r = (s2 * 0.72 + s1 * 0.28) * l_env * (0.18 if calm else 0.27)

		var double_kick := (t >= 5.40 and t < 17.35)
		var kick_on := (not calm and t < 22.4) and ((quarter % 2 == 0) or double_kick)
		var k_phase := fposmod(beat * (2.0 if t >= 14.30 and t < 17.35 else 1.0), 1.0)
		var kick := 0.0
		if kick_on:
			kick = sin(TAU * (52.0 * k_phase + 9.0 * (1.0 - exp(-k_phase * 28.0)))) * exp(-k_phase * 15.0) * 0.52

		var wn := rng.randf_range(-1.0, 1.0)
		var lp_wn := lerpf(prev_wn, wn, 0.22)
		prev_wn = lp_wn

		var snare := 0.0
		if (t >= 3.80 and t < 4.20) or (t >= 13.85 and t < 14.30) or (t >= 16.90 and t < 17.30):
			# Rapid BT3 drum fill!
			var sf := fposmod(beat * 4.0, 1.0)
			snare = (wn * 0.65 + sin(sf * TAU * 185.0) * 0.35) * exp(-sf * 11.0) * 0.42
		elif (not calm and t < 22.0) and (quarter % 2 == 1):
			snare = (wn * 0.7 + sin(beat_f * TAU * 175.0) * 0.3) * exp(-beat_f * 13.0) * 0.38

		var hat := (wn - lp_wn) * exp(-eigth_f * 36.0) * (0.03 if calm else 0.09)

		var crash := 0.0
		for ct in [1.45, 5.40, 8.50, 10.05, 13.00, 14.30, 17.30, 20.60]:
			var dt := t - float(ct)
			if dt >= 0.0 and dt < 1.25:
				crash += (wn * 0.65 - lp_wn * 0.25) * exp(-dt * 4.0) * (0.36 if ct >= 17.0 else 0.24)

		var fade := minf(1.0, t * 7.0) * clampf((TRACK_DURATION - t) / 1.5, 0.0, 1.0)
		var center := kick + bass + snare
		var l_mix := (center + gtr_drive * 0.9 + lead_l + hat * 0.8 + crash * 1.1) * fade
		var r_mix := (center + gtr_drive * 1.08 + lead_r + hat * 1.15 + crash * 0.88) * fade
		left[i] = clampf(tanh(l_mix * 1.15), -1.0, 1.0)
		right[i] = clampf(tanh(r_mix * 1.15), -1.0, 1.0)

	return _encode_stereo(left, right)
