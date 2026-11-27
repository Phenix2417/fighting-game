extends RefCounted
## Builds low-poly caricature fighters out of primitive meshes.
## Everything faces +X; the parent "facer" node turns the model.

const K := 1.0 / 108.0
const S := 1.28
const OUTLINE_COL := Color(0.07, 0.05, 0.04)

static var mats := {}
static var outline_mat: StandardMaterial3D = null
static var flash_mat: StandardMaterial3D = null

static func get_outline() -> StandardMaterial3D:
	if outline_mat == null:
		outline_mat = StandardMaterial3D.new()
		outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		outline_mat.albedo_color = OUTLINE_COL
		outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT
		outline_mat.grow = true
		outline_mat.grow_amount = 0.018
	return outline_mat

static func get_flash() -> StandardMaterial3D:
	if flash_mat == null:
		flash_mat = StandardMaterial3D.new()
		flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flash_mat.albedo_color = Color(1, 1, 1, 0.22)
		flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return flash_mat

static func mat(col: Color, outline := true, unshaded := false) -> StandardMaterial3D:
	var key := col.to_html() + str(outline) + str(unshaded)
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.7
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if outline:
		m.next_pass = get_outline()
	mats[key] = m
	return m

static func sphere(r: float, segs := 12) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = segs
	m.rings = segs / 2
	return m

static func hemi(r: float) -> SphereMesh:
	var m := sphere(r)
	m.is_hemisphere = true
	m.height = r
	return m

static func capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = max(h, r * 2.0 + 0.001)
	m.radial_segments = 10
	m.rings = 2
	return m

static func box(v: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = v
	return m

static func cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = 10
	m.rings = 1
	return m

static func add(parent: Node3D, mesh: Mesh, col: Color, pos: Vector3, list: Array, rot := Vector3.ZERO, scl := Vector3.ONE, outline := true, unshaded := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(col, outline, unshaded)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	list.append(mi)
	return mi

static func build(d: Dictionary) -> Dictionary:
	var B: float = d.build
	var L1 := 34.0 * S * K
	var L2 := 34.0 * S * K
	var T := 60.0 * S * K
	var R := 31.0 * S * K * 1.3
	var A1 := 27.0 * S * K
	var A2 := 25.0 * S * K
	var lr := 7.5 * S * K * sqrt(B)
	var meshes := []
	var root := Node3D.new()
	var facer := Node3D.new()
	root.add_child(facer)
	var visual := Node3D.new()
	facer.add_child(visual)
	var pelvis := Node3D.new()
	visual.add_child(pelvis)
	var zf := 0.11 * B
	var legs := {}
	for side in ["f", "b"]:
		var z := zf if side == "f" else -zf
		var thigh := Node3D.new()
		thigh.position = Vector3(0, 0, z)
		pelvis.add_child(thigh)
		add(thigh, capsule(lr * 1.2, L1 + lr * 2.0), d.pants, Vector3(0, -L1 / 2.0, 0), meshes)
		var knee := Node3D.new()
		knee.position = Vector3(0, -L1, 0)
		thigh.add_child(knee)
		add(knee, capsule(lr * 1.05, L2 + lr * 2.0), d.pants, Vector3(0, -L2 / 2.0, 0), meshes)
		var foot := Node3D.new()
		foot.position = Vector3(0, -L2, 0)
		knee.add_child(foot)
		add(foot, sphere(lr * 1.25, 10), d.shoe, Vector3(lr * 0.8, -lr * 0.35, 0), meshes, Vector3.ZERO, Vector3(1.9, 0.75, 1.1))
		legs[side] = [thigh, knee, foot]
	# hips
	add(pelvis, sphere(0.2 * B), d.pants, Vector3(0, 0.02, 0), meshes, Vector3.ZERO, Vector3(1.05, 0.8, 0.95))
	# torso
	var torso := Node3D.new()
	pelvis.add_child(torso)
	var tr := 0.25 * B
	add(torso, capsule(tr, T + tr * 1.2), d.suit, Vector3(0, T * 0.5, 0), meshes, Vector3.ZERO, Vector3(1, 1, 0.85))
	if B > 1.15:
		add(torso, sphere(tr * 0.95), d.suit, Vector3(tr * 0.35, T * 0.35, 0), meshes, Vector3.ZERO, Vector3(1, 1.05, 1.05))
	_outfit(torso, d, T, tr, meshes)
	var chest := Node3D.new()
	chest.position = Vector3(0, T, 0)
	torso.add_child(chest)
	# neck + head
	add(chest, cyl(R * 0.32, R * 0.36, R * 0.5), d.skin, Vector3(0, R * 0.1, 0), meshes)
	var head := Node3D.new()
	head.position = Vector3(0, R * 0.95, 0)
	chest.add_child(head)
	var face := _head(head, d, R, meshes)
	# arms
	var arms := {}
	for side in ["f", "b"]:
		var z := (tr + lr * 0.7) if side == "f" else -(tr + lr * 0.7)
		var sh := Node3D.new()
		sh.position = Vector3(0, -0.07, z)
		chest.add_child(sh)
		add(sh, sphere(lr * 1.35), d.suit, Vector3.ZERO, meshes)
		add(sh, capsule(lr * 1.1, A1 + lr * 2.0), d.suit, Vector3(0, -A1 / 2.0, 0), meshes)
		var elbow := Node3D.new()
		elbow.position = Vector3(0, -A1, 0)
		sh.add_child(elbow)
		add(elbow, capsule(lr, A2 + lr * 2.0), d.suit, Vector3(0, -A2 / 2.0, 0), meshes)
		add(elbow, sphere(lr * 1.3, 10), d.skin, Vector3(0, -A2 - lr * 0.4, 0), meshes)
		arms[side] = [sh, elbow]
	var aura := OmniLight3D.new()
	aura.light_color = d.aura
	aura.light_energy = 0.0
	aura.omni_range = 3.0
	aura.position = Vector3(0.4, 1.2, 1.0)
	root.add_child(aura)
	return {"root": root, "facer": facer, "visual": visual, "pelvis": pelvis, "torso": torso, "chest": chest,
		"head": head, "legs": legs, "arms": arms, "meshes": meshes, "face": face, "aura": aura,
		"L1": L1, "L2": L2}

static func _outfit(t: Node3D, d: Dictionary, T: float, tr: float, ml: Array) -> void:
	var fx := tr * 0.98
	var id: String = d.id
	if id == "mao":
		add(t, cyl(0.15, 0.17, 0.09), d.suit.darkened(0.15), Vector3(0, T + 0.03, 0), ml)
		for p in [Vector3(fx, T * 0.78, 0.1), Vector3(fx, T * 0.78, -0.1), Vector3(fx * 0.97, T * 0.38, 0.11), Vector3(fx * 0.97, T * 0.38, -0.11)]:
			add(t, box(Vector3(0.03, 0.1, 0.13)), d.suit.darkened(0.12), p, ml, Vector3.ZERO, Vector3.ONE, false)
		for i in 5:
			add(t, sphere(0.018, 6), Color("#d9c97a"), Vector3(fx + 0.01, T * 0.92 - i * 0.13, 0), ml, Vector3.ZERO, Vector3.ONE, false)
	elif id == "stalin":
		add(t, cyl(0.15, 0.17, 0.08), d.suit.darkened(0.1), Vector3(0, T + 0.03, 0), ml)
		add(t, cyl(tr * 1.04, tr * 1.04, 0.07), Color("#3a2e22"), Vector3(0, T * 0.15, 0), ml, Vector3.ZERO, Vector3(1, 1, 0.88))
		add(t, box(Vector3(0.03, 0.09, 0.09)), Color("#c9a23a"), Vector3(tr * 1.03, T * 0.15, 0), ml)
		for i in 4:
			add(t, sphere(0.018, 6), Color("#888888"), Vector3(fx + 0.01, T * 0.9 - i * 0.14, 0.03), ml, Vector3.ZERO, Vector3.ONE, false)
	elif id == "hitler":
		# Plain jacket, belt and tie. Deliberately no insignia of any kind.
		add(t, box(Vector3(0.05, 0.1, 0.2)), Color("#e8e0cc"), Vector3(fx * 0.9, T * 0.98, 0), ml, Vector3(0, 0, 0.3))
		add(t, box(Vector3(0.03, 0.3, 0.06)), Color("#2b2017"), Vector3(fx + 0.01, T * 0.72, 0), ml, Vector3.ZERO, Vector3.ONE, false)
		add(t, cyl(tr * 1.04, tr * 1.04, 0.07), Color("#3a2e22"), Vector3(0, T * 0.15, 0), ml, Vector3.ZERO, Vector3(1, 1, 0.88))
		add(t, box(Vector3(0.03, 0.08, 0.08)), Color("#9a8a5a"), Vector3(tr * 1.03, T * 0.15, 0), ml)
		for z in [0.12, -0.12]:
			add(t, box(Vector3(0.03, 0.09, 0.12)), d.suit.darkened(0.15), Vector3(fx * 0.96, T * 0.6, z), ml, Vector3.ZERO, Vector3.ONE, false)
	elif id == "churchill":
		add(t, box(Vector3(0.04, 0.42, 0.16)), Color("#f2efe6"), Vector3(fx * 0.92, T * 0.72, 0), ml)
		add(t, box(Vector3(0.05, 0.36, 0.3)), Color("#4a4f63"), Vector3(fx * 0.95, T * 0.38, 0), ml)
		add(t, capsule(0.012, 0.3), Color("#e0b84a"), Vector3(fx + 0.04, T * 0.42, 0), ml, Vector3(PI / 2, 0, 0), Vector3.ONE, false)
		for z in [0.06, -0.06]:
			add(t, box(Vector3(0.05, 0.08, 0.09)), Color("#8a1f2a"), Vector3(fx + 0.02, T * 0.97, z), ml, Vector3(z * 6.0, 0, 0))
		add(t, sphere(0.03, 6), Color("#8a1f2a"), Vector3(fx + 0.04, T * 0.97, 0), ml)

static func _head(h: Node3D, d: Dictionary, R: float, ml: Array) -> Dictionary:
	var id: String = d.id
	var skin: Color = d.skin
	var hair: Color = d.hair
	var dark := Color("#15110f")
	# skull
	if id == "hitler":
		add(h, sphere(R, 14), skin, Vector3.ZERO, ml, Vector3.ZERO, Vector3(0.94, 1.06, 0.92))
	elif id == "churchill":
		add(h, sphere(R * 1.04, 14), skin, Vector3.ZERO, ml)
		add(h, sphere(R, 12), skin, Vector3(R * 0.06, -R * 0.4, 0), ml, Vector3.ZERO, Vector3(1.0, 0.72, 1.15))
	else:
		add(h, sphere(R, 14), skin, Vector3.ZERO, ml, Vector3.ZERO, Vector3(1, 1.02, 1))
	# ears + nose
	for z in [R * 0.97, -R * 0.97]:
		add(h, sphere(R * 0.2, 8), skin.darkened(0.08), Vector3(-R * 0.05, 0, z), ml, Vector3.ZERO, Vector3(0.6, 1.1, 0.5))
	add(h, sphere(R * (0.24 if id == "churchill" else 0.2), 10), skin, Vector3(R * 1.0, -R * 0.03, 0), ml)
	# eyes
	var eyes_open := Node3D.new()
	h.add_child(eyes_open)
	var eyes_shut := Node3D.new()
	h.add_child(eyes_shut)
	eyes_shut.visible = false
	for z in [R * 0.34, -R * 0.34]:
		add(eyes_open, sphere(R * 0.17, 10), Color.WHITE, Vector3(R * 0.8, R * 0.12, z), ml, Vector3.ZERO, Vector3(0.55, 1.0, 0.95), false)
		add(eyes_open, sphere(R * 0.085, 8), dark, Vector3(R * 0.9, R * 0.1, z * 0.95), ml, Vector3.ZERO, Vector3.ONE, false, true)
		add(eyes_shut, box(Vector3(R * 0.06, R * 0.06, R * 0.3)), dark, Vector3(R * 0.88, R * 0.12, z), ml, Vector3(0.6, 0, 0), Vector3.ONE, false, true)
		add(eyes_shut, box(Vector3(R * 0.06, R * 0.06, R * 0.3)), dark, Vector3(R * 0.88, R * 0.12, z), ml, Vector3(-0.6, 0, 0), Vector3.ONE, false, true)
		# brows
		var brow_col := Color("#b0a898") if id == "churchill" else hair
		var tilt := 0.0
		if id == "hitler":
			tilt = 0.45 if z > 0 else -0.45
		var bt := R * (0.16 if id == "stalin" else 0.09)
		add(h, box(Vector3(R * 0.1, bt, R * 0.36)), brow_col, Vector3(R * 0.84, R * 0.38, z), ml, Vector3(tilt, 0, 0), Vector3.ONE, false)
	if id == "churchill":
		for z in [R * 0.34, -R * 0.34]:
			add(h, sphere(R * 0.18, 8), skin, Vector3(R * 0.82, R * 0.2, z), ml, Vector3.ZERO, Vector3(0.6, 0.55, 1.0), false)
	# mouth
	var mouth_c := add(h, box(Vector3(R * 0.06, R * 0.05, R * 0.36)), dark, Vector3(R * 0.94, -R * 0.46, 0), ml, Vector3.ZERO, Vector3.ONE, false, true)
	var mouth_o := add(h, sphere(R * 0.2, 8), Color("#5a1515"), Vector3(R * 0.86, -R * 0.48, 0), ml, Vector3.ZERO, Vector3(0.55, 1.0, 1.2))
	mouth_o.visible = false
	var extras := []
	if id == "mao":
		add(h, hemi(R * 1.05), hair, Vector3(-R * 0.03, 0, 0), ml, Vector3(0, 0, 0.55))
		add(h, sphere(R * 0.065, 6), Color("#3a2516"), Vector3(R * 0.78, -R * 0.66, R * 0.3), ml, Vector3.ZERO, Vector3.ONE, false)
	elif id == "stalin":
		add(h, hemi(R * 1.06), hair, Vector3(-R * 0.03, 0, 0), ml, Vector3(0, 0, 0.55))
		add(h, sphere(R, 12), hair.lightened(0.08), Vector3(-R * 0.05, R * 0.6, 0), ml, Vector3.ZERO, Vector3(1.05, 0.5, 1.05))
		add(h, capsule(R * 0.17, R * 1.2), Color("#4a423a"), Vector3(R * 1.0, -R * 0.28, 0), ml, Vector3(PI / 2, 0, 0))
		for z in [R * 0.5, -R * 0.5]:
			add(h, sphere(R * 0.14, 8), Color("#4a423a"), Vector3(R * 0.92, -R * 0.42, z), ml)
		var pipe := Node3D.new()
		h.add_child(pipe)
		add(pipe, cyl(R * 0.05, R * 0.05, R * 0.6), Color("#5a3a22"), Vector3(R * 1.25, -R * 0.55, R * 0.22), ml, Vector3(0, 0, PI / 2 + 0.2))
		add(pipe, cyl(R * 0.13, R * 0.1, R * 0.28), Color("#4a2e18"), Vector3(R * 1.55, -R * 0.5, R * 0.22), ml)
		extras.append(pipe)
	elif id == "hitler":
		add(h, hemi(R * 1.02), hair, Vector3(-R * 0.02, 0, 0), ml, Vector3(0, 0, 0.42), Vector3(0.94, 1.06, 0.94))
		add(h, box(Vector3(R * 0.18, R * 0.85, R * 0.55)), hair, Vector3(R * 0.74, R * 0.5, R * 0.18), ml, Vector3(0.95, 0, 0.35))
		add(h, box(Vector3(R * 0.14, R * 0.17, R * 0.27)), Color("#100c08"), Vector3(R * 0.99, -R * 0.29, 0), ml, Vector3.ZERO, Vector3.ONE, false)
	elif id == "churchill":
		for z in [R * 0.72, -R * 0.72]:
			add(h, sphere(R * 0.26, 8), hair, Vector3(-R * 0.45, R * 0.15, z), ml, Vector3.ZERO, Vector3(1, 0.8, 0.7))
		var cigar := Node3D.new()
		h.add_child(cigar)
		add(cigar, cyl(R * 0.08, R * 0.08, R * 0.8), Color("#7a5030"), Vector3(R * 1.3, -R * 0.5, R * 0.14), ml, Vector3(0, 0, PI / 2 - 0.15))
		add(cigar, sphere(R * 0.085, 8), Color("#ff6a1a"), Vector3(R * 1.69, -R * 0.44, R * 0.14), ml, Vector3.ZERO, Vector3.ONE, false, true)
		extras.append(cigar)
	return {"open": eyes_open, "shut": eyes_shut, "mouth_c": mouth_c, "mouth_o": mouth_o, "extras": extras}
