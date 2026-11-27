extends Node3D
## Summit Smackdown 3D: satirical low-poly arcade fighter.
## Game logic runs at a fixed 60 Hz in "arcade pixel" units; models are placed in 3D.

const Fighter = preload("res://scripts/fighter.gd")
const CharModel = preload("res://scripts/model.gd")
const Hud = preload("res://scripts/hud.gd")

const STAGE_W := 1600.0
const GRAV := 0.9
const JUMPV := 17.0
const MAXHP := 1000.0
const ROUND_TIME := 60
const K := 1.0 / 108.0
const S := 1.28

var CHARS := []
var MOVES := {}
var DIFFS := [{"n": "EASY", "l": 0.25}, {"n": "NORMAL", "l": 0.5}, {"n": "HARD", "l": 0.8}]

var scene := "title"
var paused := false
var frame := 0
var game := {"phase": "none", "t": 0, "timer": 0, "round": 1, "cutin": null, "winner": null, "time": false}
var P1 = null
var P2 = null
var ai := {}
var ai1 := {}
var cam_x := 800.0
var sel := {"cursor": 0, "p1": -1, "p2": -1, "t": 0, "diff": 1}
var projs := []
var fx := []
var shake := 0.0
var hitstop := 0
var atk_counter := 1
var keys_tapped := {}
var touches := {}
var tpad := {"l": false, "r": false, "u": false, "d": false, "active": false, "dx": 0.0, "dy": 0.0}
var tbtn := {"lp": false, "hk": false, "sp": false, "su": false}
var ttap := {"lp": false, "hk": false, "sp": false, "su": false}
var touch_mode := false
var autotest := false
var shots_dir := ""

var camera: Camera3D
var hud: Control
var world: Node3D
var lineup := []
var sfx_players := []
var sounds := {}
var banners := []
var sun_mat: StandardMaterial3D

# ------------------------------------------------------------------ setup
func _ready() -> void:
	randomize()
	touch_mode = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_setup_data()
	_build_world()
	_build_audio()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.g = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autotest"):
			autotest = true
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
	_build_lineup()
	if autotest:
		_autotest_start()

func _setup_data() -> void:
	CHARS = [
		{"id": "mao", "name": "MAO", "title": "The Great Helmsman", "skin": Color("#f2c79b"), "suit": Color("#7d8869"), "pants": Color("#727d60"), "shoe": Color("#2a2622"), "hair": Color("#1b1918"), "build": 1.18, "speed": 3.1, "power": 1.05,
			"sp_name": "Little Red Book", "su_name": "Great Leap Forward", "sp": "book", "su": "leap", "aura": Color("#ff4a3a")},
		{"id": "stalin", "name": "STALIN", "title": "Uncle Joe", "skin": Color("#e8bd95"), "suit": Color("#ddd3b2"), "pants": Color("#3d3b36"), "shoe": Color("#1d1b19"), "hair": Color("#38332e"), "build": 1.06, "speed": 3.0, "power": 1.12,
			"sp_name": "Pipe Smoke", "su_name": "Mustache Cyclone", "sp": "smoke", "su": "cyclone", "aura": Color("#9fd0ff")},
		{"id": "hitler", "name": "HITLER", "title": "The Tantrum", "skin": Color("#efc6a3"), "suit": Color("#8b7b55"), "pants": Color("#34302a"), "shoe": Color("#151413"), "hair": Color("#2a1f17"), "build": 0.94, "speed": 3.7, "power": 0.92,
			"sp_name": "Rant Wave", "su_name": "Total Meltdown", "sp": "rant", "su": "meltdown", "aura": Color("#ffd23a")},
		{"id": "churchill", "name": "CHURCHILL", "title": "The Bulldog", "skin": Color("#f4cdb0"), "suit": Color("#2e3446"), "pants": Color("#2e3446"), "shoe": Color("#111111"), "hair": Color("#d9d2c4"), "build": 1.32, "speed": 2.7, "power": 1.15,
			"sp_name": "Cigar Flick", "su_name": "Bulldog Charge", "sp": "cigar", "su": "charge", "aura": Color("#ff9a2e")},
	]
	MOVES = {
		"lp": _mv({"startup": 4, "active": 3, "recovery": 8, "dmg": 45, "reach": 62, "hy": 140, "hw": 50, "hh": 30, "type": "mid", "hs": 13, "kb": 3.5, "pose": "punch"}),
		"hk": _mv({"startup": 8, "active": 4, "recovery": 15, "dmg": 85, "reach": 80, "hy": 100, "hw": 70, "hh": 40, "type": "mid", "hs": 18, "kb": 6, "pose": "kick", "heavy": true}),
		"clp": _mv({"startup": 4, "active": 3, "recovery": 8, "dmg": 38, "reach": 60, "hy": 78, "hw": 46, "hh": 28, "type": "mid", "hs": 12, "kb": 3, "pose": "cpunch", "crouch": true}),
		"chk": _mv({"startup": 9, "active": 4, "recovery": 18, "dmg": 75, "reach": 82, "hy": 16, "hw": 76, "hh": 28, "type": "low", "hs": 20, "kb": 5, "kd": true, "pose": "sweep", "crouch": true, "heavy": true}),
		"jlp": _mv({"startup": 3, "active": 14, "recovery": 0, "dmg": 50, "reach": 46, "hy": 70, "hw": 50, "hh": 44, "type": "high", "hs": 15, "kb": 3, "pose": "jpunch", "air": true}),
		"jhk": _mv({"startup": 5, "active": 12, "recovery": 0, "dmg": 80, "reach": 58, "hy": 40, "hw": 66, "hh": 50, "type": "high", "hs": 18, "kb": 5, "pose": "jkick", "air": true, "heavy": true}),
		"sp": _mv({"startup": 13, "active": 0, "recovery": 22, "proj": true, "pose": "throw"}),
	}

func _mv(d: Dictionary) -> Dictionary:
	var base := {"startup": 0, "active": 0, "recovery": 0, "dmg": 0, "reach": 0, "hy": 110, "hw": 0, "hh": 0, "type": "mid", "hs": 12, "kb": 3,
		"pose": "", "heavy": false, "kd": false, "crouch": false, "air": false, "proj": false, "no_scale": false}
	base.merge(d, true)
	return base

func _hm(d: Dictionary) -> Dictionary:
	var base := {"dmg": 0, "type": "mid", "hs": 12, "kb": 3, "kd": false, "heavy": false, "no_scale": false, "hy": 110}
	base.merge(d, true)
	return base

# ------------------------------------------------------------------ world
func _build_world() -> void:
	world = Node3D.new()
	add_child(world)
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#1a1340")
	sm.sky_horizon_color = Color("#f08a5a")
	sm.ground_horizon_color = Color("#6b3a4a")
	sm.ground_bottom_color = Color("#20101a")
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8a6a9a")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color("#6a4060")
	env.fog_density = 0.005
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffd2a0")
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 18.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	world.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#9a7aff")
	rim.light_energy = 0.45
	rim.rotation_degrees = Vector3(-20, 200, 0)
	world.add_child(rim)
	camera = Camera3D.new()
	camera.fov = 40.0
	camera.position = Vector3(0, 1.6, 8)
	world.add_child(camera)
	# floor: generated marble tiles
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for yy in 256:
		for xx in 256:
			var tile := ((xx / 64) + (yy / 64)) % 2
			var c := Color("#7a5848") if tile == 0 else Color("#5a3c32")
			var n := sin(xx * 0.21 + yy * 0.13) * 0.03 + sin(xx * 0.05 - yy * 0.31) * 0.03
			if xx % 64 < 2 or yy % 64 < 2:
				c = Color("#3a241e")
			img.set_pixel(xx, yy, c.lightened(n) if n > 0 else c.darkened(-n))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = tex
	fm.uv1_scale = Vector3(14, 5, 1)
	fm.roughness = 0.6
	fm.metallic_specular = 0.3
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(44, 16)
	floor_mi.mesh = pm
	floor_mi.material_override = fm
	floor_mi.position = Vector3(0, 0, -2)
	world.add_child(floor_mi)
	# balustrade along the back
	var stone := CharModel.mat(Color("#8a6a58"), false)
	var stone_d := CharModel.mat(Color("#6a4c40"), false)
	var rail := MeshInstance3D.new()
	rail.mesh = CharModel.box(Vector3(44, 0.16, 0.5))
	rail.material_override = stone
	rail.position = Vector3(0, 1.05, -4.2)
	world.add_child(rail)
	var base := MeshInstance3D.new()
	base.mesh = CharModel.box(Vector3(44, 0.2, 0.6))
	base.material_override = stone_d
	base.position = Vector3(0, 0.1, -4.2)
	world.add_child(base)
	var bal := CharModel.capsule(0.11, 0.85)
	for i in 80:
		var b := MeshInstance3D.new()
		b.mesh = bal
		b.material_override = stone
		b.position = Vector3(-20 + i * 0.5, 0.6, -4.2)
		world.add_child(b)
	# pillars with banners (plain colours, no emblems)
	var cols := [Color("#b8323a"), Color("#c9a23a"), Color("#3a6ab8"), Color("#3a8a5a"), Color("#7a3ab8"), Color("#b8323a"), Color("#c9a23a")]
	for i in 7:
		var px := -12.0 + i * 4.0
		var p := MeshInstance3D.new()
		p.mesh = CharModel.cyl(0.28, 0.32, 4.6)
		p.material_override = CharModel.mat(Color("#b89a80"))
		p.position = Vector3(px, 2.3, -4.9)
		world.add_child(p)
		var cap := MeshInstance3D.new()
		cap.mesh = CharModel.box(Vector3(0.9, 0.25, 0.9))
		cap.material_override = CharModel.mat(Color("#c9aa90"))
		cap.position = Vector3(px, 4.65, -4.9)
		world.add_child(cap)
		var bn := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.8, 2.2)
		bn.mesh = q
		var bm := StandardMaterial3D.new()
		bm.albedo_color = cols[i]
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bn.material_override = bm
		bn.position = Vector3(px, 3.1, -4.55)
		world.add_child(bn)
		banners.append(bn)
	# distant city silhouettes
	var sil := CharModel.mat(Color("#2b1838"), false, true)
	var win_m := CharModel.mat(Color("#ffcf7a"), false, true)
	for i in 34:
		var bx := -34.0 + i * 2.1 + randf() * 0.8
		var bw := 1.0 + randf() * 1.4
		var bh := 2.0 + randf() * 6.0
		var bz := -22.0 - randf() * 8.0
		var mi := MeshInstance3D.new()
		mi.mesh = CharModel.box(Vector3(bw, bh, bw))
		mi.material_override = sil
		mi.position = Vector3(bx, bh / 2.0 - 0.5, bz)
		world.add_child(mi)
		if randf() < 0.35:
			var dm := MeshInstance3D.new()
			dm.mesh = CharModel.hemi(bw * 0.45)
			dm.material_override = sil
			dm.position = Vector3(bx, bh - 0.5, bz)
			world.add_child(dm)
		elif randf() < 0.3:
			var sp := MeshInstance3D.new()
			sp.mesh = CharModel.cyl(0.0, bw * 0.35, 2.5)
			sp.material_override = sil
			sp.position = Vector3(bx, bh + 0.75, bz)
			world.add_child(sp)
		for w in 4:
			var wm := MeshInstance3D.new()
			wm.mesh = CharModel.box(Vector3(0.12, 0.18, 0.02))
			wm.material_override = win_m
			wm.position = Vector3(bx - bw * 0.3 + randf() * bw * 0.6, randf() * (bh - 1.0), bz + bw / 2.0 + 0.01)
			world.add_child(wm)
	# setting sun
	var sun_mi := MeshInstance3D.new()
	sun_mi.mesh = CharModel.sphere(4.0, 24)
	sun_mat = StandardMaterial3D.new()
	sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun_mat.albedo_color = Color("#ffd9a0")
	sun_mi.material_override = sun_mat
	sun_mi.position = Vector3(6, 3.5, -60)
	world.add_child(sun_mi)

# ------------------------------------------------------------------ audio
func _build_audio() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	sounds["hit"] = _wav(0.13, 2200.0, 180.0, 60.0, 0.6, 0.3)
	sounds["heavy"] = _wav(0.24, 1300.0, 120.0, 40.0, 0.7, 0.4)
	sounds["block"] = _wav(0.07, 5000.0, 900.0, 600.0, 0.35, 0.2)
	sounds["whoosh"] = _wav(0.11, 900.0, 0.0, 0.0, 0.18, 0.0)
	sounds["proj"] = _wav(0.2, 0.0, 500.0, 250.0, 0.0, 0.25)
	sounds["super"] = _wav(0.55, 0.0, 200.0, 900.0, 0.0, 0.35)
	sounds["ko"] = _wav(1.0, 800.0, 400.0, 50.0, 0.5, 0.4)
	sounds["select"] = _wav(0.08, 0.0, 660.0, 990.0, 0.0, 0.25)
	sounds["bell"] = _wav(0.6, 0.0, 1200.0, 1180.0, 0.0, 0.3)

func _wav(dur: float, noise_cut: float, f1: float, f2: float, noise_vol: float, tone_vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var lp := 0.0
	var a := 1.0
	if noise_cut > 0.0:
		a = clamp(noise_cut / rate * 6.28, 0.01, 1.0)
	for i in n:
		var t := float(i) / n
		var env := pow(1.0 - t, 2.0)
		var f := f1 * pow(f2 / f1, t) if f1 > 0.0 else 0.0
		phase += f / rate
		var tone := (1.0 if fmod(phase, 1.0) < 0.5 else -1.0) * tone_vol
		lp += (randf() * 2.0 - 1.0 - lp) * a
		var v := (tone + lp * noise_vol * 2.0) * env
		data.encode_s16(i * 2, int(clamp(v, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w

func sfx(name: String) -> void:
	if not sounds.has(name) or autotest:
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = sounds[name]
			p.play()
			return

# ------------------------------------------------------------------ models
func _attach_model(f) -> void:
	f.model = CharModel.build(f.def)
	world.add_child(f.model.root)

func _free_model(f) -> void:
	if f != null and f.model.has("root") and is_instance_valid(f.model.root):
		f.model.root.queue_free()

func _build_lineup() -> void:
	for l in lineup:
		_free_model(l)
	lineup = []
	for i in CHARS.size():
		var f = Fighter.new(CHARS[i], 0)
		f.state = "idle"
		f.anim = i * 17
		_attach_model(f)
		lineup.append(f)

func _clear_lineup() -> void:
	for l in lineup:
		_free_model(l)
	lineup = []

# ------------------------------------------------------------------ input
func blank_inp() -> Dictionary:
	return {"left": false, "right": false, "up": false, "down": false, "lp": false, "hk": false, "sp": false, "su": false}

func _k(code: int) -> bool:
	return Input.is_physical_key_pressed(code) or keys_tapped.has(code)

func read_p1() -> Dictionary:
	var r := {
		"left": _k(KEY_A) or _k(KEY_LEFT) or tpad.l,
		"right": _k(KEY_D) or _k(KEY_RIGHT) or tpad.r,
		"up": _k(KEY_W) or _k(KEY_UP) or tpad.u,
		"down": _k(KEY_S) or _k(KEY_DOWN) or tpad.d,
		"lp": _k(KEY_J) or tbtn.lp or ttap.lp,
		"hk": _k(KEY_K) or tbtn.hk or ttap.hk,
		"sp": _k(KEY_L) or tbtn.sp or ttap.sp,
		"su": _k(KEY_I) or _k(KEY_SEMICOLON) or tbtn.su or ttap.su,
	}
	keys_tapped.clear()
	for k in ttap:
		ttap[k] = false
	return r

func screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func pad_center() -> Vector2:
	return Vector2(125, screen_size().y - 120)

func buttons() -> Array:
	var s := screen_size()
	return [
		{"n": "lp", "p": Vector2(s.x - 178, s.y - 78), "r": 42.0, "label": "P", "col": Color("#3fa9ff")},
		{"n": "hk", "p": Vector2(s.x - 75, s.y - 122), "r": 42.0, "label": "K", "col": Color("#ff5a4a")},
		{"n": "sp", "p": Vector2(s.x - 148, s.y - 178), "r": 36.0, "label": "S", "col": Color("#ffd23a")},
		{"n": "su", "p": Vector2(s.x - 55, s.y - 222), "r": 31.0, "label": "SUPER", "col": Color("#c06bff")},
	]

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		keys_tapped[event.physical_keycode] = true
		match event.physical_keycode:
			KEY_ENTER, KEY_SPACE, KEY_J:
				menu_key("ok")
			KEY_LEFT, KEY_A:
				menu_key("l")
			KEY_RIGHT, KEY_D:
				menu_key("r")
			KEY_ESCAPE, KEY_BACKSPACE:
				menu_key("back")
	elif event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if scene != "fight" or game.phase == "matchEnd":
				menu_tap(p)
				return
			var s := screen_size()
			if p.y < 80 and abs(p.x - s.x / 2.0) < 50:
				paused = not paused
				return
			var kind := ""
			var bname := ""
			for b in buttons():
				if p.distance_to(b.p) < b.r * 1.3:
					kind = "btn"
					bname = b.n
					break
			if kind == "" and p.x < s.x * 0.45:
				kind = "pad"
			if kind != "":
				touches[event.index] = {"kind": kind, "name": bname, "p": p}
				if kind == "btn":
					ttap[bname] = true
		else:
			touches.erase(event.index)
		_recompute_touch()
	elif event is InputEventScreenDrag:
		if touches.has(event.index):
			var t = touches[event.index]
			t.p = event.position
			if t.kind == "btn":
				for b in buttons():
					if event.position.distance_to(b.p) < b.r * 1.2:
						t.name = b.n
						break
			_recompute_touch()

func _recompute_touch() -> void:
	tpad.l = false
	tpad.r = false
	tpad.u = false
	tpad.d = false
	tpad.active = false
	for k in tbtn:
		tbtn[k] = false
	var pc := pad_center()
	for id in touches:
		var t = touches[id]
		if t.kind == "pad":
			tpad.active = true
			var d: Vector2 = t.p - pc
			tpad.dx = clamp(d.x, -82.0, 82.0)
			tpad.dy = clamp(d.y, -82.0, 82.0)
			if d.length() > 16.0:
				var nrm := d.normalized()
				if nrm.x > 0.38: tpad.r = true
				if nrm.x < -0.38: tpad.l = true
				if nrm.y < -0.5: tpad.u = true
				if nrm.y > 0.5: tpad.d = true
		elif t.kind == "btn":
			tbtn[t.name] = true

# ------------------------------------------------------------------ menus
func menu_tap(p: Vector2) -> void:
	touch_mode = touch_mode or DisplayServer.is_touchscreen_available()
	var s := screen_size()
	if scene == "title":
		sfx("select")
		scene = "select"
		sel = {"cursor": 0, "p1": -1, "p2": -1, "t": 0, "diff": sel.diff}
		return
	if scene == "select":
		for i in DIFFS.size():
			var r := diff_rect(i)
			if r.has_point(p):
				sel.diff = i
				sfx("select")
				return
		if p.x < 130 and p.y < 60:
			menu_key("back")
			return
		if p.y > 80 and p.y < s.y - 80:
			var i := int(clamp(floor(p.x / (s.x / CHARS.size())), 0, CHARS.size() - 1))
			sel.cursor = i
			menu_key("ok")
		return
	if scene == "fight" and game.phase == "matchEnd" and game.t > 40:
		_back_to_select()

func diff_rect(i: int) -> Rect2:
	var s := screen_size()
	return Rect2(s.x / 2.0 - 165 + i * 110, s.y - 62, 100, 40)

func menu_key(k: String) -> void:
	if scene == "title":
		if k == "ok":
			menu_tap(Vector2.ZERO)
		return
	if scene == "select":
		var n := CHARS.size()
		if k == "l":
			sel.cursor = (sel.cursor + n - 1) % n
			sfx("select")
		elif k == "r":
			sel.cursor = (sel.cursor + 1) % n
			sfx("select")
		elif k == "ok":
			if sel.p1 < 0:
				sel.p1 = sel.cursor
				sfx("select")
				sel.cursor = (sel.cursor + 1) % n
			elif sel.p2 < 0:
				sel.p2 = sel.cursor
				sel.t = 0
				sfx("bell")
		elif k == "back":
			if sel.p2 >= 0:
				sel.p2 = -1
			elif sel.p1 >= 0:
				sel.p1 = -1
			else:
				scene = "title"
		return
	if scene == "fight":
		if k == "ok" and game.phase == "matchEnd" and game.t > 40:
			_back_to_select()
		elif k == "back":
			paused = not paused

func _back_to_select() -> void:
	sfx("select")
	_free_model(P1)
	_free_model(P2)
	for p in projs:
		if is_instance_valid(p.node):
			p.node.queue_free()
	projs = []
	scene = "select"
	sel = {"cursor": sel.p1, "p1": -1, "p2": -1, "t": 0, "diff": sel.diff}
	_build_lineup()

# ------------------------------------------------------------------ match flow
func start_match() -> void:
	_clear_lineup()
	_free_model(P1)
	_free_model(P2)
	P1 = Fighter.new(CHARS[sel.p1], 0)
	P2 = Fighter.new(CHARS[sel.p2], 1)
	_attach_model(P1)
	_attach_model(P2)
	ai = make_ai(DIFFS[sel.diff].l)
	ai1 = make_ai(0.5)
	game = {"phase": "intro", "t": 0, "round": 1, "timer": ROUND_TIME * 60, "cutin": null, "winner": null, "time": false}
	scene = "fight"
	start_round()

func start_round() -> void:
	P1.reset()
	P2.reset()
	for p in projs:
		if is_instance_valid(p.node):
			p.node.queue_free()
	projs = []
	game.phase = "intro"
	game.t = 0
	game.timer = ROUND_TIME * 60
	game.cutin = null
	cam_x = (P1.x + P2.x) / 2.0
	sfx("bell")

func _physics_process(_delta: float) -> void:
	step_game()
	frame += 1

func step_game() -> void:
	if scene == "select":
		sel.t += 1
		if sel.p1 >= 0 and sel.p2 >= 0 and sel.t > 45:
			start_match()
		for f in lineup:
			f.anim += 1
		return
	if scene == "title":
		for f in lineup:
			f.anim += 1
		return
	if scene != "fight" or paused:
		return
	game.t += 1
	if game.cutin != null:
		game.cutin.t -= 1
		if game.cutin.t <= 0:
			game.cutin = null
		tick_fx()
		return
	if hitstop > 0:
		hitstop -= 1
		shake *= 0.9
		return
	if game.phase == "intro" and game.t >= 110:
		game.phase = "fight"
		game.t = 0
		P1.state = "idle"
		P2.state = "idle"
	if game.phase == "ko" and game.t < 70 and game.t % 3 != 0:
		tick_fx()
		return
	if game.phase == "matchEnd":
		return
	if game.phase == "fight":
		game.timer -= 1
		if game.timer <= 0:
			game.timer = 0
			end_round(true)
	var i1: Dictionary = ai_input(P1, P2, ai1) if autotest else read_p1()
	var i2: Dictionary = ai_input(P2, P1, ai)
	update_fighter(P1, i1 if game.phase == "fight" else blank_inp(), P2)
	update_fighter(P2, i2 if game.phase == "fight" else blank_inp(), P1)
	for f in [P1, P2]:
		f.landed = false
		if f.y > 0 or f.vy > 0:
			f.vy -= GRAV
			f.y += f.vy
			if f.y <= 0:
				f.y = 0.0
				f.vy = 0.0
				f.landed = true
		f.x += f.vx
		if f.y == 0 and f.state != "walk" and f.state != "super" and f.state != "jump":
			f.vx *= 0.82
	# push boxes
	var dx: float = P2.x - P1.x
	var min_d: float = 26.0 * S * (P1.def.build + P2.def.build)
	if abs(dx) < min_d and abs(P1.y - P2.y) < 140:
		var push: float = (min_d - abs(dx)) / 2.0
		var sg := 1.0 if dx >= 0 else -1.0
		P1.x -= sg * push
		P2.x += sg * push
	for f in [P1, P2]:
		f.x = clamp(f.x, 40.0, STAGE_W - 40.0)
	var maxsep := 870.0
	if abs(P2.x - P1.x) > maxsep:
		var c: float = (P1.x + P2.x) / 2.0
		var sg2 := 1.0 if P2.x > P1.x else -1.0
		P1.x = c - sg2 * maxsep / 2.0
		P2.x = c + sg2 * maxsep / 2.0
	if game.phase == "fight":
		for pair in [[P1, P2], [P2, P1]]:
			var a = pair[0]
			var b = pair[1]
			var h = active_hitbox(a)
			if h != null and hittable(b) and b.last_hit_key != h.key and h.box.intersects(hurtbox(b)):
				h.m.hy = h.box.position.y + h.box.size.y / 2.0 - b.y
				resolve_hit(a, b, h.m, h.key, a.x)
		for p in projs:
			if p.dead:
				continue
			var b = P2 if p.owner == P1 else P1
			if p.cool > 0:
				p.cool -= 1
				continue
			var pb := Rect2(p.x - p.w / 2.0, p.y - p.h / 2.0, p.w, p.h)
			if hittable(b) and pb.intersects(hurtbox(b)):
				var key := str(p.id) + "_" + str(p.hitN)
				if b.last_hit_key != key:
					p.m.hy = p.y - b.y
					resolve_hit(p.owner, b, p.m, key, p.x - p.vx * 3.0)
					p.hitN += 1
					p.cool = 18
					if p.hitN >= p.maxHits:
						p.dead = true
						sparks(p.x, p.y, Color.WHITE, 8, false)
		for i in projs.size():
			for j in range(i + 1, projs.size()):
				var a = projs[i]
				var b = projs[j]
				if a.dead or b.dead or a.owner == b.owner:
					continue
				if abs(a.x - b.x) < (a.w + b.w) / 2.0 and abs(a.y - b.y) < (a.h + b.h) / 2.0:
					a.dead = true
					b.dead = true
					sparks((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, Color.WHITE, 14, true)
					sfx("block")
	for p in projs:
		p.t += 1
		p.x += p.vx
		p.life -= 1
		if p.type == "smoke":
			p.w = 74.0 + p.t * 0.25
			p.h = p.w
		if p.type == "rant":
			p.h = 110.0 + p.t * 3.0
		if p.life <= 0 or p.x < -100 or p.x > STAGE_W + 100:
			p.dead = true
	var keep := []
	for p in projs:
		if p.dead:
			if is_instance_valid(p.node):
				p.node.queue_free()
		else:
			keep.append(p)
	projs = keep
	for f in [P1, P2]:
		if f.combo_t > 0:
			f.combo_t -= 1
		if f.red_hp > f.hp:
			f.red_hp -= max(1.5, (f.red_hp - f.hp) * 0.03)
			if f.red_hp < f.hp:
				f.red_hp = f.hp
	if game.phase == "fight" and (P1.hp <= 0 or P2.hp <= 0):
		end_round(false)
	if game.phase == "ko":
		if game.t == 150 and game.winner != null:
			var w = game.winner
			w.state = "win"
			w.st = 0
			w.vx = 0.0
		if game.t >= 270:
			var w = game.winner
			if w != null and w.wins >= 2:
				game.phase = "matchEnd"
				game.t = 0
			else:
				game.round += 1
				start_round()
	tick_fx()

func end_round(time_up: bool) -> void:
	game.phase = "ko"
	game.t = 0
	game.time = time_up
	var w = null
	if P1.hp > P2.hp:
		w = P1
	elif P2.hp > P1.hp:
		w = P2
	game.winner = w
	if w != null:
		w.wins += 1
		var l = P2 if w == P1 else P1
		l.dead = true
		if l.state != "knockdown":
			l.state = "knockdown"
			l.st = 0
			l.vy = 8.0
			l.y = max(l.y, 1.0)
			l.vx = (-1.0 if l.x < w.x else 1.0) * 4.0
	sfx("bell" if time_up else "ko")
	shake = 12.0

# ------------------------------------------------------------------ fighter logic
func hurtbox(f) -> Rect2:
	var w: float = 58.0 * S * f.def.build
	var h := 178.0 * S
	if f.crouching or f.state == "crouch":
		h = 118.0 * S
	if f.state == "jump":
		h = 150.0 * S
	return Rect2(f.x - w / 2.0, f.y, w, h)

func mbox(f, reach: float, hy: float, hw: float, hh: float) -> Rect2:
	var cx: float = f.x + f.facing * reach * S
	var cy: float = f.y + hy * S
	return Rect2(cx - hw * S / 2.0, cy - hh * S / 2.0, hw * S, hh * S)

func hittable(b) -> bool:
	return not (b.state in ["knockdown", "getup", "ko"]) and not b.dead

func to_idle(f) -> void:
	f.state = "jump" if f.y > 0 else "idle"
	f.st = 0
	f.atk = null
	f.atk_hit = false
	if f.y <= 0:
		f.vx = 0.0

func start_attack(f, key: String) -> void:
	var m: Dictionary = MOVES[key]
	f.atk = m
	f.atk_key = key
	f.st = 0
	f.atk_id = atk_counter
	atk_counter += 1
	f.atk_hit = false
	if not m.air:
		f.state = "attack"
		f.vx = 0.0
		f.crouching = m.crouch
	sfx("whoosh")
	if m.proj:
		f.sp_cd = 55

func start_super(f) -> void:
	f.meter = 0.0
	f.state = "super"
	f.st = 0
	f.atk = null
	f.atk_id = atk_counter
	atk_counter += 1
	f.atk_hit = false
	f.s_landed = 0
	f.vx = 0.0
	f.crouching = false
	f.spin = 0.0
	game.cutin = {"f": f, "t": 48}
	sfx("super")

func spawn_proj(f) -> void:
	var d = f.def
	var dir: float = f.facing
	var p := {"owner": f, "id": atk_counter, "hitN": 0, "cool": 0, "t": 0, "type": d.sp, "vx": dir * 8.0, "x": f.x + dir * 60.0 * S, "y": f.y + 128.0 * S,
		"w": 42.0, "h": 34.0, "life": 200, "maxHits": 1, "dead": false, "m": _hm({"dmg": 70, "hs": 16, "kb": 5})}
	atk_counter += 1
	if d.sp == "smoke":
		p.vx = dir * 3.4
		p.w = 74.0
		p.h = 74.0
		p.life = 160
		p.maxHits = 2
		p.m = _hm({"dmg": 42, "hs": 18, "kb": 3})
	elif d.sp == "rant":
		p.vx = dir * 9.5
		p.x = f.x + dir * 55.0 * S
		p.w = 70.0
		p.h = 110.0
		p.y = f.y + 110.0 * S
		p.life = 26
		p.m = _hm({"dmg": 62, "hs": 16, "kb": 10})
	elif d.sp == "cigar":
		p.vx = dir * 12.0
		p.w = 30.0
		p.h = 18.0
		p.y = f.y + 138.0 * S
		p.life = 120
		p.m = _hm({"dmg": 55, "hs": 14, "kb": 4})
	p.node = _proj_node(p)
	world.add_child(p.node)
	projs.append(p)
	sfx("proj")

func update_fighter(f, inp: Dictionary, o) -> void:
	f.anim += 1
	if f.sp_cd > 0:
		f.sp_cd -= 1
	if f.flash > 0:
		f.flash -= 1
	var pr := {}
	for k in inp:
		pr[k] = inp[k] and not f.prev.get(k, false)
	f.prev = inp
	var free: bool = game.phase == "fight"
	if f.state in ["idle", "walk", "crouch"]:
		if f.y == 0:
			f.facing = 1 if o.x >= f.x else -1
		var back: bool = inp.left if f.facing == 1 else inp.right
		var fwd: bool = inp.right if f.facing == 1 else inp.left
		f.hold_back = back
		f.crouching = inp.down
		if not free:
			f.state = "idle"
			f.vx = 0.0
		elif pr.su and f.meter >= 100:
			start_super(f)
		elif pr.sp and f.sp_cd == 0:
			start_attack(f, "sp")
		elif pr.lp:
			start_attack(f, "clp" if inp.down else "lp")
		elif pr.hk:
			start_attack(f, "chk" if inp.down else "hk")
		elif inp.up:
			f.state = "jump"
			f.st = 0
			f.vy = JUMPV
			if fwd:
				f.vx = f.def.speed * 1.5 * f.facing
			elif back:
				f.vx = -f.def.speed * 1.4 * f.facing
			else:
				f.vx = 0.0
			f.atk = null
			f.crouching = false
		elif inp.down:
			f.state = "crouch"
			f.vx = 0.0
		elif fwd:
			f.state = "walk"
			f.vx = f.def.speed * f.facing
		elif back:
			f.state = "walk"
			f.vx = -f.def.speed * 0.78 * f.facing
		else:
			f.state = "idle"
			f.vx = 0.0
	elif f.state == "jump":
		f.crouching = false
		f.hold_back = false
		if f.atk != null:
			f.st += 1
		elif free and (pr.lp or pr.hk):
			start_attack(f, "jlp" if pr.lp else "jhk")
		if f.landed:
			f.state = "idle"
			f.atk = null
			f.vx = 0.0
			f.st = 0
	elif f.state == "attack":
		var m = f.atk
		f.st += 1
		if m.proj and f.st == m.startup:
			spawn_proj(f)
		var total: int = m.startup + m.active + m.recovery
		if f.atk_hit and f.st > m.startup + m.active and free:
			if pr.sp and f.sp_cd == 0:
				start_attack(f, "sp")
			elif pr.su and f.meter >= 100:
				start_super(f)
			elif not m.heavy and pr.lp:
				start_attack(f, "clp" if inp.down else "lp")
			elif not m.heavy and pr.hk:
				start_attack(f, "chk" if inp.down else "hk")
		if f.state == "attack" and f.atk == m and f.st >= total:
			to_idle(f)
	elif f.state == "hitstun" or f.state == "blockstun":
		f.st += 1
		if f.st >= f.stun:
			to_idle(f)
	elif f.state == "knockdown":
		f.st += 1
		if f.y == 0 and f.vy == 0 and f.st > 4:
			f.lie += 1
			f.vx *= 0.7
			if f.lie == 1:
				shake = max(shake, 5.0)
				dust(f.x, 10)
				sfx("heavy")
			if f.lie > 48 and not f.dead:
				f.state = "getup"
				f.st = 0
				f.lie = 0
	elif f.state == "getup":
		f.st += 1
		f.vx = 0.0
		if f.st >= 22:
			to_idle(f)
	elif f.state == "super":
		update_super(f, o)
	elif f.state == "ko":
		f.vx *= 0.9
	elif f.state == "win" or f.state == "intro":
		f.vx = 0.0
		f.st += 1

func update_super(f, o) -> void:
	var k: String = f.def.su
	f.st += 1
	var t: int = f.st
	if k == "leap":
		if t == 10:
			f.vy = 19.5
			f.vx = clamp((o.x - f.x) / 43.0, -13.0, 13.0)
			sfx("whoosh")
		if t > 10 and f.landed and f.s_landed == 0:
			f.s_landed = t
			shake = 14.0
			dust(f.x, 40)
			sfx("heavy")
			ring(f.x, 8.0, f.def.aura)
		if f.s_landed > 0 and t > f.s_landed + 30:
			to_idle(f)
		if t > 200:
			to_idle(f)
	elif k == "cyclone":
		if t >= 10 and t < 70:
			f.vx = f.facing * 3.3
			if t % 6 == 0:
				sfx("whoosh")
		else:
			f.vx = 0.0
		if t >= 92:
			to_idle(f)
	elif k == "meltdown":
		if t >= 6 and t < 54:
			f.vx = f.facing * 3.6
			if t % 5 == 0:
				sfx("whoosh")
		else:
			f.vx *= 0.8
		if t == 62:
			dust(f.x + f.facing * 60.0, 20)
			sfx("heavy")
		if t >= 102:
			to_idle(f)
	elif k == "charge":
		if t >= 12 and t < 42:
			f.vx = f.facing * 12.5
			if t % 4 == 0:
				dust(f.x - f.facing * 20.0, 4)
		else:
			f.vx *= 0.75
		if t >= 72:
			to_idle(f)

func super_hitbox(f):
	var k: String = f.def.su
	var t: int = f.st
	var id := str(f.atk_id)
	if k == "leap":
		if t > 12 and f.s_landed == 0 and f.vy < 0 and f.y > 0:
			return {"box": mbox(f, 10, 40, 120, 120), "m": _hm({"dmg": 110, "type": "high", "hs": 20, "kb": 6, "kd": true, "no_scale": true}), "key": id + "a"}
		if f.s_landed > 0 and t < f.s_landed + 6:
			return {"box": mbox(f, 0, 30, 300, 70), "m": _hm({"dmg": 150, "hs": 20, "kb": 9, "kd": true, "no_scale": true, "heavy": true}), "key": id + "b"}
	elif k == "cyclone":
		if t >= 10 and t < 64:
			return {"box": mbox(f, 0, 100, 170, 160), "m": _hm({"dmg": 30, "hs": 16, "kb": 1.2, "no_scale": true}), "key": id + "_" + str((t - 10) / 6)}
		if t >= 64 and t < 70:
			return {"box": mbox(f, 20, 100, 180, 160), "m": _hm({"dmg": 90, "hs": 20, "kb": 9, "kd": true, "no_scale": true, "heavy": true}), "key": id + "f"}
	elif k == "meltdown":
		if t >= 6 and t < 52:
			return {"box": mbox(f, 55, 120, 90, 110), "m": _hm({"dmg": 21, "hs": 14, "kb": 0.8, "no_scale": true}), "key": id + "_" + str((t - 6) / 5)}
		if t >= 54 and t < 59:
			return {"box": mbox(f, 65, 110, 110, 120), "m": _hm({"dmg": 80, "hs": 20, "kb": 9, "kd": true, "no_scale": true, "heavy": true}), "key": id + "f"}
	elif k == "charge":
		if t >= 12 and t < 40:
			return {"box": mbox(f, 45, 100, 90, 150), "m": _hm({"dmg": 40, "hs": 16, "kb": 1.5, "no_scale": true}), "key": id + "_" + str((t - 12) / 7)}
		if t >= 40 and t < 46:
			return {"box": mbox(f, 55, 100, 110, 150), "m": _hm({"dmg": 100, "hs": 20, "kb": 11, "kd": true, "no_scale": true, "heavy": true}), "key": id + "f"}
	return null

func active_hitbox(f):
	if f.state == "super":
		return super_hitbox(f)
	var m = f.atk
	if m == null or m.proj:
		return null
	if (f.state == "attack" or (f.state == "jump" and m.air)) and f.st >= m.startup and f.st < m.startup + m.active:
		return {"box": mbox(f, m.reach, m.hy, m.hw, m.hh), "m": m.duplicate(), "key": str(f.atk_id)}
	return null

func resolve_hit(a, b, m: Dictionary, key: String, px: float) -> void:
	b.last_hit_key = key
	a.atk_hit = true
	var dir := 1.0 if px < b.x else -1.0
	var can_block: bool = b.state in ["idle", "walk", "crouch", "blockstun"] and b.y == 0 and b.hold_back
	if can_block:
		if m.type == "low" and not b.crouching:
			can_block = false
		if m.type == "high" and b.crouching:
			can_block = false
	var hx: float = (a.x + b.x) / 2.0 + dir * 10.0
	var hy: float = b.y + m.hy
	if can_block:
		b.hp -= m.dmg * 0.12 * a.def.power
		b.state = "blockstun"
		b.st = 0
		b.stun = int(round(m.hs * 0.75))
		b.vx = dir * m.kb * 0.9
		a.meter = min(100.0, a.meter + 3)
		b.meter = min(100.0, b.meter + 5)
		hitstop = 4
		sparks(hx, hy, Color("#8fd3ff"), 8, false)
		popup(b, "BLOCK", Color("#8fd3ff"))
		sfx("block")
	else:
		var comboing: bool = b.state == "hitstun" or (b.state == "knockdown" and b.y > 0)
		a.combo = a.combo + 1 if comboing else 1
		var sc: float = 1.0 if m.no_scale else max(0.35, 1.0 - (a.combo - 1) * 0.12)
		b.hp -= m.dmg * a.def.power * sc
		var air: bool = b.y > 0
		if m.kd or air or b.hp <= 0:
			b.state = "knockdown"
			b.st = 0
			b.lie = 0
			b.vy = max(b.vy, 10.0 if m.kd else 7.0)
			b.y = max(b.y, 1.0)
			b.vx = dir * (m.kb + 1.5)
			b.atk = null
		else:
			b.state = "hitstun"
			b.st = 0
			b.stun = m.hs
			b.vx = dir * m.kb
			b.atk = null
		b.crouching = false
		a.meter = min(100.0, a.meter + 8)
		b.meter = min(100.0, b.meter + 6)
		b.flash = 8
		hitstop = 9 if (m.heavy or m.kd) else 6
		shake = max(shake, 9.0 if m.heavy else 4.0)
		sparks(hx, hy, Color("#ffcf4a") if m.heavy else Color("#fff3b0"), 18 if m.heavy else 11, true)
		sfx("heavy" if (m.heavy or m.kd) else "hit")
		if a.combo >= 2:
			a.combo_show = a.combo
			a.combo_t = 70
	if b.hp < 0:
		b.hp = 0.0

# ------------------------------------------------------------------ AI
func make_ai(level: float) -> Dictionary:
	return {"level": level, "mode": "wait", "t": 20.0, "step": 0, "react": 0, "low": false}

func ai_input(f, o, a: Dictionary) -> Dictionary:
	var inp := blank_inp()
	if game.phase != "fight":
		return inp
	var dx: float = o.x - f.x
	var dist: float = abs(dx)
	var F := "right" if dx > 0 else "left"
	var B := "left" if dx > 0 else "right"
	if a.react > 0:
		a.react -= 1
	var o_atk: bool = (o.state == "attack" and o.atk != null and not o.atk.proj) or o.state == "super" or (o.state == "jump" and o.atk != null)
	var incoming := false
	for p in projs:
		if p.owner != f and abs(p.x - f.x) < 240 and sign(p.vx) == sign(f.x - p.x):
			incoming = true
	if ((o_atk and dist < 200) or incoming) and a.react <= 0 and a.mode != "block":
		a.react = 14
		if randf() < a.level:
			if incoming and randf() < 0.35:
				a.mode = "jumpin"
				a.step = 0
				a.t = 30.0
			else:
				a.mode = "block"
				a.t = 16.0 + randf() * 10.0
				a.low = (o.atk != null and o.atk.type == "low") or (o.crouching and randf() < 0.7)
	a.t -= 1
	if a.t <= 0:
		a.step = 0
		var r := randf()
		if f.meter >= 100 and dist < 280 and r < 0.55:
			a.mode = "super"
		elif dist > 330:
			a.mode = "special" if (r < 0.3 and f.sp_cd == 0) else ("approach" if r < 0.85 else "wait")
		elif dist > 115:
			if r < 0.22: a.mode = "jumpin"
			elif r < 0.38 and f.sp_cd == 0: a.mode = "special"
			elif r < 0.5: a.mode = "retreat"
			else: a.mode = "approach"
		else:
			if r < 0.38: a.mode = "combo"
			elif r < 0.55: a.mode = "sweep"
			elif r < 0.7: a.mode = "block"
			elif r < 0.8: a.mode = "jumpin"
			else: a.mode = "retreat"
		match a.mode:
			"approach": a.t = 12.0 + randf() * 30.0
			"combo": a.t = 34.0
			"jumpin": a.t = 40.0
			_: a.t = 14.0 + randf() * 20.0
		a.low = randf() < 0.4
	var s: int = a.step
	a.step += 1
	match a.mode:
		"approach":
			inp[F] = true
			if dist < 85:
				a.t = 0.0
		"retreat":
			inp[B] = true
		"block":
			inp[B] = true
			inp.down = a.low
		"special":
			inp.sp = s == 0
		"super":
			inp.su = s == 0
		"jumpin":
			if s < 2:
				inp.up = true
				inp[F] = true
			elif f.y > 0 and f.vy < 3 and dist < 150 and f.atk == null:
				inp["hk" if randf() < 0.5 else "lp"] = true
		"combo":
			if dist > 90 and s < 8:
				inp[F] = true
			else:
				inp.lp = s % 9 == 0 and s < 20
				inp.hk = s == 24
				if s == 24 and f.meter >= 100 and randf() < 0.5:
					inp.hk = false
					inp.su = true
		"sweep":
			inp.down = true
			inp.hk = s == 3
	return inp

# ------------------------------------------------------------------ effects
func wpos(x: float, y: float, z := 0.35) -> Vector3:
	return Vector3((x - 800.0) * K, y * K, z)

func _unshaded(col: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func sparks(x: float, y: float, col: Color, n: int, big: bool) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = n
	p.explosiveness = 1.0
	p.lifetime = 0.35
	var sm := CharModel.sphere(0.035 if big else 0.025, 6)
	sm.material = _unshaded(col.lightened(0.3))
	p.mesh = sm
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 3.0 if big else 2.0
	p.initial_velocity_max = 8.0 if big else 5.0
	p.gravity = Vector3(0, -6, 0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	p.position = wpos(x, y, 0.6)
	world.add_child(p)
	p.emitting = true
	fx.append({"node": p, "life": 50, "kind": "free"})
	# flash ball
	var mi := MeshInstance3D.new()
	mi.mesh = CharModel.sphere(0.16 if big else 0.1, 10)
	var m := _unshaded(col, 0.85)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mi.material_override = m
	mi.position = wpos(x, y, 0.6)
	world.add_child(mi)
	fx.append({"node": mi, "life": 8, "max": 8, "kind": "burst", "mat": m})

func ring(x: float, y: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 24
	tm.ring_segments = 6
	mi.mesh = tm
	var m := _unshaded(col, 0.9)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mi.material_override = m
	mi.position = wpos(x, y, 0.0)
	world.add_child(mi)
	fx.append({"node": mi, "life": 22, "max": 22, "kind": "ring", "mat": m})

func dust(x: float, n: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = max(4, n / 2)
	p.explosiveness = 0.9
	p.lifetime = 0.7
	var sm := CharModel.sphere(0.12, 6)
	sm.material = _unshaded(Color("#c9b9a0"), 0.6)
	p.mesh = sm
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -0.5, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, 0.02, 0.3)
	p.position = wpos(x, 4.0, 0.0)
	world.add_child(p)
	p.emitting = true
	fx.append({"node": p, "life": 80, "kind": "free"})

func popup(f, text: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.outline_size = 14
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.006
	l.position = wpos(f.x, f.y + 240.0 * S, 0.8)
	world.add_child(l)
	fx.append({"node": l, "life": 36, "max": 36, "kind": "popup"})

func tick_fx() -> void:
	var keep := []
	for e in fx:
		e.life -= 1
		var n = e.node
		if not is_instance_valid(n):
			continue
		if e.kind == "burst":
			var k: float = float(e.life) / e.max
			n.scale = Vector3.ONE * (1.0 + (1.0 - k) * 1.5)
			e.mat.albedo_color.a = k * 0.85
		elif e.kind == "ring":
			var k: float = float(e.life) / e.max
			n.scale = Vector3.ONE * (0.3 + (1.0 - k) * 2.6)
			e.mat.albedo_color.a = k
		elif e.kind == "popup":
			n.position.y += 0.012
			n.modulate.a = min(1.0, e.life / 12.0)
		if e.life <= 0:
			n.queue_free()
		else:
			keep.append(e)
	fx = keep
	if shake > 0:
		shake *= 0.86
	if shake < 0.3:
		shake = 0.0

func _proj_node(p: Dictionary) -> Node3D:
	var n := Node3D.new()
	var dir: float = sign(p.vx)
	match p.type:
		"book":
			var b := MeshInstance3D.new()
			b.mesh = CharModel.box(Vector3(0.38, 0.3, 0.1))
			b.material_override = CharModel.mat(Color("#d01e1e"))
			n.add_child(b)
			var pg := MeshInstance3D.new()
			pg.mesh = CharModel.box(Vector3(0.34, 0.26, 0.11))
			pg.material_override = CharModel.mat(Color("#f4ecd0"), false)
			pg.position = Vector3(0.03, 0, 0)
			n.add_child(pg)
			var lt := OmniLight3D.new()
			lt.light_color = Color("#ff4a3a")
			lt.light_energy = 1.5
			lt.omni_range = 1.5
			n.add_child(lt)
		"smoke":
			for i in 6:
				var s := MeshInstance3D.new()
				s.mesh = CharModel.sphere(0.25 + randf() * 0.12, 8)
				s.material_override = _unshaded(Color("#d8dce0"), 0.55)
				s.position = Vector3(cos(i * 1.05) * 0.22, sin(i * 1.05) * 0.22, 0)
				n.add_child(s)
		"rant":
			var l := Label3D.new()
			l.text = "#@!$%!"
			l.font_size = 96
			l.outline_size = 18
			l.modulate = Color("#ffe066")
			l.outline_modulate = Color("#15110f")
			l.pixel_size = 0.005
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			n.add_child(l)
			var tm := TorusMesh.new()
			tm.inner_radius = 0.5
			tm.outer_radius = 0.58
			var r := MeshInstance3D.new()
			r.mesh = tm
			var m := _unshaded(Color("#ffd23a"), 0.6)
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			r.material_override = m
			r.rotation = Vector3(0, 0, PI / 2)
			n.add_child(r)
		"cigar":
			var c := MeshInstance3D.new()
			c.mesh = CharModel.cyl(0.04, 0.04, 0.22)
			c.material_override = CharModel.mat(Color("#7a5030"))
			c.rotation = Vector3(0, 0, PI / 2)
			n.add_child(c)
			var tip := MeshInstance3D.new()
			tip.mesh = CharModel.sphere(0.09, 8)
			var tm2 := _unshaded(Color("#ffb040"), 0.9)
			tm2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			tip.material_override = tm2
			tip.position = Vector3(0.13 * dir, 0, 0)
			n.add_child(tip)
			var lt2 := OmniLight3D.new()
			lt2.light_color = Color("#ff8a1a")
			lt2.light_energy = 1.2
			lt2.omni_range = 1.2
			n.add_child(lt2)
	n.position = wpos(p.x, p.y, 0.3)
	return n

# ------------------------------------------------------------------ rendering
func _process(_delta: float) -> void:
	var t := frame * 0.05
	for i in banners.size():
		banners[i].rotation.y = sin(t + i) * 0.12
	if scene == "fight" and P1 != null:
		for f in [P1, P2]:
			apply_pose(f, get_pose(f))
		for p in projs:
			if is_instance_valid(p.node):
				p.node.position = wpos(p.x, p.y, 0.3)
				if p.type == "book":
					p.node.rotation.z = -p.t * 0.35 * sign(p.vx)
				elif p.type == "smoke":
					p.node.scale = Vector3.ONE * (p.w / 74.0)
					p.node.rotation.z = p.t * 0.05
				elif p.type == "rant":
					p.node.scale = Vector3.ONE * (1.0 + p.t * 0.04)
		_update_fight_camera()
	else:
		_update_menu_camera()
	if autotest:
		_autotest_tick()

func _update_fight_camera() -> void:
	var target_x: float = clamp((P1.x + P2.x) / 2.0, 470.0, STAGE_W - 470.0)
	cam_x = lerp(cam_x, target_x, 0.15)
	var sep: float = abs(P1.x - P2.x)
	var dist: float = 6.6 + max(0.0, sep - 300.0) * 0.0045
	var cy := 1.55
	var look := Vector3((cam_x - 800.0) * K, 1.05, 0)
	var pos := Vector3(look.x, cy, dist)
	if game.cutin != null:
		var f = game.cutin.f
		var hk := 1.0 - float(game.cutin.t) / 48.0
		var hp := wpos(f.x, f.y + 190.0 * S, 0)
		var cpos := hp + Vector3(f.facing * 1.4, 0.15, 3.3)
		var e: float = min(1.0, hk * 3.0)
		pos = pos.lerp(cpos, e)
		look = look.lerp(hp, e)
	var sh := Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.012
	camera.position = camera.position.lerp(pos, 0.25) if game.cutin == null else pos
	camera.position += sh
	camera.look_at(look + sh, Vector3.UP)

func _update_menu_camera() -> void:
	var xs := [-3.3, -1.1, 1.1, 3.3]
	var s := screen_size()
	var aspect := s.x / s.y
	var dist: float = 8.4 * clamp(1.78 / aspect, 0.8, 1.4)
	for i in lineup.size():
		var f = lineup[i]
		var chosen: bool = (sel.p1 == i or sel.p2 == i) and scene == "select"
		f.state = "win" if chosen else "idle"
		if not chosen:
			f.st = 0
		apply_pose(f, get_pose(f))
		f.model.root.position = Vector3(xs[i], 0, 0)
		f.model.facer.rotation.y = -PI / 2 + 0.45
		var cur: bool = scene == "select" and sel.cursor == i and sel.p2 < 0
		f.model.aura.light_energy = 2.0 if cur else 0.0
	var sway := sin(frame * 0.006) * 0.4 if scene == "title" else 0.0
	camera.position = Vector3(sway, 1.7, dist)
	camera.look_at(Vector3(0, 1.15, 0), Vector3.UP)

func get_pose(f) -> Dictionary:
	var t: int = f.anim
	var st: String = f.state
	var P := {"lean": 0.06, "head": 0.0, "fT": 0.2, "fS": 0.02, "bT": -0.2, "bS": -0.06, "fU": 0.55, "fF": 2.35, "bU": 0.3, "bF": 2.15,
		"lie": 0.0, "hurt": false, "mouth": 0, "spin": 0.0, "bob": 0.0}
	if st == "idle" or st == "intro":
		var b := sin(t * 0.11)
		P.bob = b * 2.0
		P.fU += b * 0.06
		P.bU -= b * 0.05
		P.fT = 0.22 + b * 0.02
		P.bT = -0.22 - b * 0.02
		P.fS = 0.02 - b * 0.04
		if st == "intro":
			P.fU = 0.2 + sin(t * 0.15) * 0.2
			P.fF = 0.6
			P.bU = 0.1
			P.bF = 0.3
			P.mouth = 1 if t % 30 < 15 else 0
	elif st == "walk":
		var dirw: float = sign(f.vx) * f.facing
		if dirw == 0:
			dirw = 1
		var ph: float = t * 0.22 * dirw
		P.fT = 0.05 + sin(ph) * 0.45
		P.bT = 0.05 - sin(ph) * 0.45
		P.fS = P.fT - 0.25 - max(0.0, cos(ph)) * 0.5
		P.bS = P.bT - 0.25 - max(0.0, -cos(ph)) * 0.5
		P.bob = abs(sin(ph)) * 3.0
		P.fU = 0.55 - sin(ph) * 0.2
		P.bU = 0.3 + sin(ph) * 0.2
		if f.hold_back and _is_threat(f):
			P.fU = 1.0
			P.fF = 2.85
			P.bU = 0.9
			P.bF = 2.95
			P.lean = -0.08
	elif st == "crouch":
		_crouch(P)
		P.fU = 0.9
		P.fF = 2.6
	elif st == "jump":
		_jump(P)
		if f.atk != null:
			var m = f.atk
			var e: float = min(1.0, float(f.st) / max(1, m.startup))
			if m.pose == "jpunch":
				P.fU = lerp(1.0, 1.9, e)
				P.fF = lerp(2.6, 1.75, e)
				P.lean = 0.25
			else:
				P.fT = lerp(1.1, 1.0, e)
				P.fS = lerp(-0.2, 1.2, e)
				P.lean = -0.1
	elif st == "attack":
		var m = f.atk
		var s: int = f.st
		var e := 0.0
		if s < m.startup:
			e = -(float(s) / m.startup) * 0.35
		elif s < m.startup + m.active:
			e = 1.0
		else:
			e = 1.0 - float(s - m.startup - m.active) / max(1, m.recovery)
		var ep: float = max(0.0, e)
		match m.pose:
			"punch":
				P.fU = lerp(0.55, 1.62, ep) + min(e, 0.0)
				P.fF = lerp(2.35, 1.6, ep)
				P.lean = 0.06 + 0.18 * ep
				P.bU = 0.1
				P.bF = 1.9
				P.mouth = 1 if ep > 0.9 else 0
			"kick":
				P.fT = lerp(0.2, 1.62, ep)
				P.fS = lerp(0.02, 1.55, ep)
				P.bT = -0.12
				P.bS = -0.12
				P.lean = -0.3 * ep + 0.06
				P.fU = 0.2
				P.fF = 1.4
				P.bU = -0.4
				P.bF = 0.5
				P.mouth = 1 if ep > 0.9 else 0
			"cpunch":
				_crouch(P)
				P.fU = lerp(0.9, 1.6, ep)
				P.fF = lerp(2.6, 1.55, ep)
			"sweep":
				_crouch(P)
				P.fT = lerp(1.25, 1.45, ep)
				P.fS = lerp(-0.25, 1.58, ep)
				P.bT = 0.9
				P.bS = -1.2
				P.lean = 0.4
				P.fU = 1.3
				P.fF = 1.8
			"throw":
				var kk: float = float(s) / m.startup if s < m.startup else 1.0
				if s < m.startup:
					P.fU = lerp(0.4, -1.2, kk)
					P.fF = -0.6
					P.lean = -0.15
				else:
					P.fU = lerp(-1.2, 1.6, min(1.0, float(s - m.startup) / 4.0 + 0.5))
					P.fF = 1.55
					P.lean = 0.2
				P.mouth = 1
				if f.def.sp == "rant":
					P.fU = 1.9
					P.fF = 2.6
					P.bU = 1.9
					P.bF = 2.8
					P.lean = 0.2
					P.mouth = 2
	elif st == "hitstun":
		var kh: float = 1.0 - float(f.st) / max(1, f.stun)
		P.lean = -0.35 * kh
		P.head = -0.35 * kh
		P.fU = -0.3
		P.fF = 0.4
		P.bU = -0.6
		P.bF = -0.2
		P.hurt = true
		P.mouth = 1
		P.fT = 0.35
		P.bT = -0.35
	elif st == "blockstun":
		P.fU = 1.0
		P.fF = 2.85
		P.bU = 0.9
		P.bF = 2.95
		P.lean = -0.08
	elif st == "knockdown" or st == "ko":
		P.hurt = true
		P.mouth = 1
		P.fU = 2.6
		P.fF = 2.9
		P.bU = 2.3
		P.bF = 2.6
		P.fT = 0.6
		P.fS = 0.3
		P.bT = 0.3
		P.bS = 0.1
		P.lie = clamp(f.st / 14.0, 0.0, 1.0) if f.y > 0 else 1.0
	elif st == "getup":
		var kg: float = 1.0 - f.st / 22.0
		_crouch(P)
		P.lie = kg
		P.lean = 0.3 * kg
	elif st == "win":
		var kw: float = min(1.0, f.st / 15.0)
		P.fU = lerp(0.5, 2.9, kw)
		P.fF = lerp(2.3, 3.1, kw)
		P.bU = 0.2
		P.bF = 1.4
		P.mouth = 1
		P.bob = abs(sin(f.anim * 0.12)) * 6.0
		if scene != "fight":
			f.st += 1
	elif st == "super":
		var s: int = f.st
		var k: String = f.def.su
		P.mouth = 2
		if k == "leap":
			if s < 10:
				_crouch(P)
				P.fU = -0.5
				P.bU = -0.6
			elif f.s_landed == 0:
				_jump(P)
				P.fU = 2.9
				P.fF = 3.1
				P.bU = 2.7
				P.bF = 3.0
				P.fT = 0.9
				P.fS = 0.1
			else:
				_crouch(P)
				P.fU = 1.6
				P.fF = 1.6
				P.bU = 1.4
				P.bF = 1.5
		elif k == "cyclone":
			if s >= 10 and s < 70:
				P.spin = (s - 10) * 0.55
				P.fU = 1.57
				P.fF = 1.57
				P.bU = 1.57
				P.bF = 1.57
				P.lean = 0.0
			else:
				P.fU = 1.6
				P.fF = 1.6
		elif k == "meltdown":
			if s < 54:
				P.fU = 1.3 + sin(s * 1.4) * 0.9
				P.fF = 1.4 + sin(s * 1.4 + 1.0) * 0.8
				P.bU = 1.3 + cos(s * 1.3) * 0.9
				P.bF = 1.5 + cos(s * 1.5) * 0.8
				P.lean = 0.2 + sin(s * 0.9) * 0.1
				P.fT = 0.3 + sin(s * 0.8) * 0.4
				P.bT = -0.3 - sin(s * 0.8) * 0.4
				P.fS = P.fT - 0.3
				P.bS = P.bT - 0.3
			elif s < 62:
				P.lean = 0.4
				P.fU = 1.6
				P.fF = 1.6
				P.fT = 1.2
				P.fS = 1.0
			else:
				P.lie = -1.0
				P.hurt = true
				P.fU = 2.8
				P.bU = 2.6
				P.fT = -0.2
				P.bT = 0.3
		elif k == "charge":
			if s < 12:
				P.lean = -0.25
				P.fU = -0.6
				P.bU = -0.6
			elif s < 46:
				var ph := s * 0.6
				P.lean = 0.6
				P.head = -0.4
				P.fT = 0.3 + sin(ph) * 0.7
				P.bT = 0.3 - sin(ph) * 0.7
				P.fS = P.fT - 0.6
				P.bS = P.bT - 0.6
				P.fU = 0.2
				P.fF = 0.5
				P.bU = -0.6
				P.bF = -0.3
			else:
				P.lean = 0.1
	return P

func _crouch(P: Dictionary) -> void:
	P.fT = 1.25
	P.fS = -0.25
	P.bT = 0.75
	P.bS = -1.0
	P.lean = 0.25

func _jump(P: Dictionary) -> void:
	P.fT = 1.1
	P.fS = -0.2
	P.bT = 0.35
	P.bS = -0.9
	P.fU = 1.0
	P.fF = 2.6
	P.bU = 0.8
	P.bF = 2.4

func _is_threat(f) -> bool:
	if P1 == null:
		return false
	var o = P2 if f == P1 else P1
	return (o.state == "attack" or o.state == "super") and abs(o.x - f.x) < 200

func apply_pose(f, P: Dictionary) -> void:
	var m: Dictionary = f.model
	var L1: float = m.L1
	var L2: float = m.L2
	var hip_h: float = max(cos(P.fT) * L1 + cos(P.fS) * L2, cos(P.bT) * L1 + cos(P.bS) * L2)
	m.pelvis.position.y = hip_h + P.bob * K * S
	var lf = m.legs.f
	var lb = m.legs.b
	lf[0].rotation.z = P.fT
	lf[1].rotation.z = P.fS - P.fT
	lf[2].rotation.z = -P.fS
	lb[0].rotation.z = P.bT
	lb[1].rotation.z = P.bS - P.bT
	lb[2].rotation.z = -P.bS
	m.torso.rotation.z = -P.lean
	var af = m.arms.f
	var ab = m.arms.b
	af[0].rotation.z = P.fU + P.lean
	af[1].rotation.z = P.fF - P.fU
	ab[0].rotation.z = P.bU + P.lean
	ab[1].rotation.z = P.bF - P.bU
	m.head.rotation.z = -P.head + P.lean * 0.5
	m.visual.rotation.z = PI / 2.0 * P.lie
	m.visual.position.y = 0.17 * abs(P.lie)
	if scene == "fight":
		var base := -0.32 if f.facing == 1 else PI + 0.32
		m.facer.rotation.y = base + P.spin
		m.root.position = wpos(f.x, f.y, 0.0)
		m.aura.light_energy = 1.0 if f.state == "super" else 0.0
	var hurt: bool = P.hurt
	m.face.open.visible = not hurt
	m.face.shut.visible = hurt
	m.face.mouth_o.visible = P.mouth > 0
	m.face.mouth_c.visible = P.mouth == 0
	for e in m.face.extras:
		e.visible = P.mouth == 0 and not hurt
	var fl: bool = f.flash > 0 and f.flash % 2 == 0
	if fl != m.get("flashing", false):
		m.flashing = fl
		for mi in m.meshes:
			mi.material_overlay = CharModel.get_flash() if fl else null

# ------------------------------------------------------------------ autotest
var _at := {"frame": 0, "shot": 0}
func _autotest_start() -> void:
	scene = "title"

func _autotest_tick() -> void:
	_at.frame += 1
	var fr: int = _at.frame
	var plan := {20: "title", 90: "select", 260: "intro", 400: "fight1", 520: "fight2", 640: "fight3", 760: "fight4", 900: "fight5"}
	if fr == 60:
		scene = "select"
		sel = {"cursor": 1, "p1": 0, "p2": -1, "t": 0, "diff": 1}
	if fr == 120:
		sel.p2 = 2
		sel.t = 0
	if fr == 560 and P1 != null:
		P1.meter = 100.0
		ai1.mode = "super"
		ai1.step = 0
		ai1.t = 5
	if fr == 600 and P1 != null:
		P1.x = P2.x - 150 * P1.facing
	if plan.has(fr) and shots_dir != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(shots_dir + "/" + str(fr) + "_" + plan[fr] + ".png")
		print("shot ", fr, " scene=", scene, " phase=", game.phase, " hp=", (P1.hp if P1 else 0), "/", (P2.hp if P2 else 0))
	if fr == 1000:
		get_tree().quit()
