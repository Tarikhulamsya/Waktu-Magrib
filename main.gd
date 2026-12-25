extends Node3D
const HOME := 300.0
var state := "menu"
var girl := false
var t := 0.0
var z := 0.0
var lane := 0
var vy := 0.0
var y := 0.0
var slide := 0.0
var stumble := 0.0
var gap := 9.0
var beat := 0.0
var auto := false
var kid: Node3D; var ghost: Node3D; var mom: Node3D; var ball: Node3D
var cam := Camera3D.new(); var sun := DirectionalLight3D.new()
var env := Environment.new()
var ui := CanvasLayer.new()
var info: Label
var obs: Array = []   # [z, lane, type, node, done]
var sfx := {}

func box(p: Node, size: Vector3, pos: Vector3, c: Color, mesh: Mesh = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if mesh == null:
		mesh = BoxMesh.new(); mesh.size = size
	var mat := StandardMaterial3D.new(); mat.albedo_color = c; mat.roughness = 0.9
	m.mesh = mesh; m.material_override = mat; m.position = pos; p.add_child(m); return m

func ball_mesh(r: float) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = 16; s.rings = 8; return s

func capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new(); c.radius = r; c.height = h; c.radial_segments = 12; return c

func person(shirt: Color, long_hair: bool, s := 1.0) -> Node3D:
	var n := Node3D.new(); add_child(n); n.scale = Vector3.ONE * s
	var skin := Color("b9805a")
	box(n, Vector3.ZERO, Vector3(0, 0.85, 0), shirt, capsule(0.22, 0.65))
	box(n, Vector3.ZERO, Vector3(0, 1.38, 0), skin, ball_mesh(0.21))
	box(n, Vector3.ZERO, Vector3(0, 1.46, 0.04), Color("111015"), ball_mesh(0.21))
	if long_hair: box(n, Vector3(0.4, 0.75, 0.12), Vector3(0, 1.1, 0.18), Color("111015"))
	for i in 4:
		var j := Node3D.new(); n.add_child(j); j.name = "j%d" % i
		var leg := i < 2
		j.position = Vector3((-0.12 if i % 2 == 0 else 0.12) * (1.0 if leg else 2.4), 0.62 if leg else 1.08, 0)
		box(j, Vector3.ZERO, Vector3(0, -0.28, 0), Color("35354a") if leg else skin, capsule(0.08, 0.6))
	return n

func swing(n: Node3D, speed: float, amp: float) -> void:
	for i in 4:
		var d := 1.0 if i == 0 or i == 3 else -1.0
		var j: Node3D = n.get_node("j%d" % i)
		j.rotation.x = sin(t * speed) * amp * d

func tone(freq: float, dur: float, decay: float, noise := 0.0, vib := 0.0) -> AudioStreamPlayer:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050
	var n := int(dur * 22050); var d := PackedByteArray(); d.resize(n * 2); var ph := 0.0
	for i in n:
		var s := i / 22050.0
		ph += TAU * freq * (1.0 + vib * sin(s * 34.0)) / 22050.0
		var v := (sin(ph) * (1.0 - noise) + randf_range(-1, 1) * noise) * exp(-s * decay) * minf(1.0, s * 200)
		d.encode_s16(i * 2, int(v * 20000))
	w.data = d
	var p := AudioStreamPlayer.new(); p.stream = w; add_child(p); return p

func _ready() -> void:
	auto = "--autotest" in OS.get_cmdline_user_args()
	add_child(cam); add_child(ui); add_child(sun)
	sun.rotation_degrees = Vector3(-22, 40, 0); sun.shadow_enabled = true
	env.background_mode = Environment.BG_COLOR; env.fog_enabled = true
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sfx = {"tong": tone(420, 0.5, 9, 0.05), "step": tone(90, 0.08, 40, 0.6), "kick": tone(120, 0.15, 25, 0.3),
		"frog": tone(150, 0.3, 8, 0.1, 0.3), "laugh": tone(620, 1.2, 2, 0.1, 0.25), "hit": tone(70, 0.4, 8, 0.6),
		"warn": tone(900, 0.12, 15), "scream": tone(980, 1.3, 1, 0.45, 0.2)}
	build_world()
	menu()

func build_world() -> void:
	box(self, Vector3(60, 0.2, 380), Vector3(0, -0.1, -150), Color("3d5a2a"))
	box(self, Vector3(7, 0.2, 380), Vector3(0, -0.08, -150), Color("77553a"))
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for i in range(0, 62):
		for side in [-1, 1]:
			var p := Vector3(side * rng.randf_range(6, 9), 0, -i * 5.5)
			if i % 3 == 0:   # rumah
				box(self, Vector3(3, 2.2, 3.5), p + Vector3(0, 1.1, 0), Color("9a8a6a"))
				var roof := PrismMesh.new(); roof.size = Vector3(3.8, 1.4, 4)
				box(self, Vector3.ZERO, p + Vector3(0, 2.9, 0), Color("7a3426"), roof)
				box(self, Vector3(0.1, 0.8, 0.8), p + Vector3(-side * 1.51, 1.2, 0), Color("e0a84a"))
			else:            # pohon pisang
				box(self, Vector3.ZERO, p + Vector3(0, 1.3, 0), Color("56703a"), capsule(0.18, 2.6))
				for k in 5:
					var leaf := box(self, Vector3(1.8, 0.05, 0.55), p + Vector3(0, 2.6, 0), Color("2f6b2c"))
					leaf.rotation = Vector3(0, k * 1.26, 0.35); leaf.translate_object_local(Vector3(0.8, 0, 0))
	# rumah tujuan
	var h := Vector3(0, 0, -HOME - 4)
	for x in [-2.6, 2.6]: box(self, Vector3(2.8, 3, 0.4), h + Vector3(x, 1.5, 0), Color("a8956f"))
	box(self, Vector3(8, 0.6, 1), h + Vector3(0, 3.2, 0), Color("7a3426"))
	var lamp := OmniLight3D.new(); lamp.position = h + Vector3(0, 2.6, 1); lamp.light_color = Color("ffb453")
	lamp.light_energy = 3; lamp.omni_range = 12; add_child(lamp)
	# rintangan: 0 kodok (lompat), 1 pelepah (slide), 2 gerobak (hindari)
	var plan := [[35,0,0],[55,0,1],[75,0,2],[95,-1,2],[112,1,0],[132,0,1],[152,1,2],[170,-1,0],[190,0,1],[208,0,2],[228,0,0],[248,-1,2],[268,0,1]]
	for o in plan:
		var n := Node3D.new(); add_child(n); n.position = Vector3(o[1] * 2.0, 0, -o[0])
		if o[2] == 0:
			box(n, Vector3.ZERO, Vector3(0, 0.3, 0), Color("4d7a32"), ball_mesh(0.45))
			for x in [-0.22, 0.22]: box(n, Vector3.ZERO, Vector3(x, 0.7, 0.2), Color("e8d24a"), ball_mesh(0.11))
		elif o[2] == 1:
			n.position.x = 0
			box(n, Vector3(7, 0.35, 0.5), Vector3(0, 1.35, 0), Color("5c6b25"))
			for x in range(-3, 4): box(n, Vector3(0.7, 0.6, 0.1), Vector3(x, 1.65, 0), Color("39662a")).rotation.z = 0.5
		else:
			box(n, Vector3(1.6, 1.1, 0.9), Vector3(0, 0.9, 0), Color("8c2f2a"))
			box(n, Vector3(1.8, 0.1, 1.1), Vector3(0, 2.2, 0), Color("d8c9a0"))
			for x in [-0.6, 0.6]: box(n, Vector3.ZERO, Vector3(x, 0.3, 0.5), Color("1b1b1b"), ball_mesh(0.3))
		obs.append([float(o[0]), o[1], o[2], n, false])

func label(text: String, size: int, ypos: float) -> Label:
	var l := Label.new(); l.text = text; ui.add_child(l)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 10)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); l.position.y = ypos
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l

func button(text: String, pos: Vector2, f: Callable, w := 360.0, preset := Control.PRESET_CENTER_TOP) -> Button:
	var b := Button.new(); b.text = text; ui.add_child(b); b.add_theme_font_size_override("font_size", 32)
	b.set_anchors_preset(preset); b.size = Vector2(w, 90); b.position += pos; b.pressed.connect(f); return b

func clear() -> void:
	for c in ui.get_children(): c.free()

func sky(c: String, light: float) -> void:
	env.background_color = Color(c); env.fog_light_color = Color(c); env.fog_density = 0.022
	env.ambient_light_color = Color(c).lightened(0.3); sun.light_energy = light; sun.light_color = Color("ffb27a")

func reset() -> void:
	clear(); get_tree().paused = false
	for n in [kid, ghost, mom, ball]:
		if n: n.free()
	t = 0; z = 0; lane = 0; y = 0; vy = 0; slide = 0; stumble = 0; gap = 9; beat = 0
	kid = person(Color("b5485d") if girl else Color("c9402f"), girl)
	mom = person(Color("5b7f8c"), true, 1.35); mom.position = Vector3(1.2, 0, -HOME - 3); mom.rotation.y = PI
	ghost = person(Color("cfcbbd"), true, 1.7); ghost.visible = false
	for x in [-0.08, 0.08]: box(ghost, Vector3.ZERO, Vector3(x, 1.4, -0.2), Color("ff2a1a"), ball_mesh(0.035))
	ball = box(self, Vector3.ZERO, Vector3(0, 0.2, -1), Color("8a8f99") if girl else Color.WHITE, ball_mesh(0.2))
	for o in obs:
		o[4] = false; o[3].position.y = 0

func menu() -> void:
	state = "menu"; reset(); sky("c98a5a", 1.2)
	cam.position = Vector3(2, 2, -4); cam.look_at(Vector3(0, 1, 0))
	label("MAGRIB: PULANG SEBELUM KENTONGAN", 56, 50)
	button("MULAI", Vector2(-180, 190), start)
	button("KARAKTER: " + ("PEREMPUAN" if girl else "LAKI-LAKI"), Vector2(-180, 295), func(): girl = not girl; menu())
	button("PENGATURAN", Vector2(-180, 400), settings)
	button("KELUAR", Vector2(-180, 505), func(): get_tree().quit())

func settings() -> void:
	clear(); label("PENGATURAN", 48, 60)
	var i := 0
	for q in [["LOW", 0.6, false], ["MEDIUM", 0.8, false], ["HIGH", 1.0, true]]:
		button("GRAFIS " + q[0], Vector2(-180, 160 + i * 100), func(): get_viewport().scaling_3d_scale = q[1]; sun.shadow_enabled = q[2])
		i += 1
	button("SUARA ON / OFF", Vector2(-180, 460), func(): AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0)))
	button("KEMBALI", Vector2(-180, 570), menu)

func start() -> void:
	reset(); state = "intro"
	info = label("Pukul 16.30 — " + ("masak-masakan" if girl else "main bola") + " bersama teman", 34, 40)
	for x in [-1.8, 1.8]:
		var f := person(Color("3f7fb0"), x > 0, 0.95); f.position = Vector3(x, 0, -1.5); f.rotation.y = x * 0.7
		f.add_to_group("friends")
	button("LEWATI", Vector2(-200, 20), chase, 180, Control.PRESET_TOP_RIGHT)

func chase() -> void:
	state = "run"; clear(); get_tree().call_group("friends", "queue_free")
	ball.visible = false; ghost.visible = true; sky("3a2a4a", 0.6); sfx.laugh.play()
	info = label("LARI PULANG!", 34, 20)
	var br := Control.PRESET_BOTTOM_RIGHT; var bl := Control.PRESET_BOTTOM_LEFT
	button("◀", Vector2(30, -120), move.bind(-1), 160, bl)
	button("▶", Vector2(210, -120), move.bind(1), 160, bl)
	button("SLIDE", Vector2(-370, -120), do_slide, 160, br)
	button("LOMPAT", Vector2(-190, -120), jump, 160, br)
	button("II", Vector2(-130, 20), pause, 100, Control.PRESET_TOP_RIGHT)
	for b in ui.get_children():
		if b is Button: b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS; b.focus_mode = Control.FOCUS_NONE

func move(d: int) -> void: lane = clampi(lane + d, -1, 1)
func jump() -> void:
	if y <= 0: vy = 7.5; slide = 0
func do_slide() -> void:
	if y <= 0: slide = 0.8

func pause() -> void:
	get_tree().paused = true
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, 0.7); ui.add_child(dim); dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bs := [button("LANJUT", Vector2(-180, 180), func(): get_tree().paused = false; chase_ui()),
		button("ULANGI", Vector2(-180, 290), start), button("MENU", Vector2(-180, 400), menu),
		button("SUARA ON / OFF", Vector2(-180, 510), func(): AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0)))]
	for n in bs + [dim]: n.process_mode = Node.PROCESS_MODE_ALWAYS

func chase_ui() -> void:
	var keep := [z, gap, lane]; chase(); z = keep[0]; gap = keep[1]; lane = keep[2]

func finish(win: bool) -> void:
	state = "end"; clear()
	if auto: print("RESULT win=", win, " z=", z); get_tree().quit(0)
	if win:
		label("Ibu: “Cepat masuk! Dari tadi dicariin!”", 34, 60)
		await get_tree().create_timer(3).timeout
		if state != "end": return
		var black := ColorRect.new(); black.color = Color(0, 0, 0, 0.85); ui.add_child(black); black.set_anchors_preset(Control.PRESET_FULL_RECT)
		label("Pintu tertutup. Kamu tertidur...\nDi kejauhan, rambut hitam itu masih menunggu.", 30, 80)
		label("LEVEL COMPLETE", 64, 230)
	else:
		sfx.scream.play()
		ghost.position = Vector3(kid.position.x, -1.2, -z - 0.2); ghost.rotation.y = PI
		cam.position = ghost.position + Vector3(0, 2.4, -1.3); cam.look_at(ghost.position + Vector3(0, 2.35, 0))
		label("GAME OVER", 80, 80)
	button("COBA LAGI", Vector2(-180, 400), start)
	button("KEMBALI KE MENU", Vector2(-180, 510), menu)

func _process(dt: float) -> void:
	if get_tree().paused: return
	t += dt
	if state == "intro":
		swing(kid, 5, 0.4)
		get_tree().call_group("friends", "rotate_y", sin(t * 3) * 0.01)
		if not girl:
			ball.position = Vector3(sin(t * 2.5) * 1.5, 0.2, -1.2)
			if fmod(t, 1.25) < dt: sfx.kick.play()
		cam.position = Vector3(sin(t * 0.2) * 2, 2.2, -5); cam.look_at(Vector3(0, 0.9, 0))
		if t > 5 and beat == 0: info.text = "Ibu: “WOYYY... PULANG NAK! UDAH MAGRIB!”"; beat = 1
		for k in 3:
			if t > 7 + k and beat == k + 1: sfx.tong.play(); info.text = "TONG... ".repeat(k + 1); beat += 1
		if t > 10.5: chase()
	elif state == "run":
		stumble = maxf(0, stumble - dt); slide = maxf(0, slide - dt)
		var speed := 5.0 if stumble > 0 else 9.0
		z += speed * dt; gap = minf(9, gap + dt * (-3.0 if stumble > 0 else 0.35))
		vy -= 20 * dt; y = maxf(0, y + vy * dt)
		kid.position = Vector3(lerpf(kid.position.x, lane * 2.0, dt * 12), y, -z)
		swing(kid, 14, 0.9)
		kid.rotation.x = 1.2 if slide > 0 else (-0.5 if stumble > 0 else -0.12)
		ghost.position = Vector3(lerpf(ghost.position.x, kid.position.x, dt * 2), 0.3 + sin(t * 7) * 0.2, -z + gap)
		swing(ghost, 9, 1.3); ghost.rotation.z = sin(t * 11) * 0.12
		cam.position = cam.position.lerp(Vector3(kid.position.x * 0.5, 3.1, -z + 5.2), dt * 6)
		cam.look_at(Vector3(kid.position.x * 0.6, 1, -z - 4))
		beat -= dt
		if beat <= 0:
			beat = clampf(gap / 16.0, 0.22, 0.6); sfx.step.play()
			if gap < 5 and not sfx.laugh.playing: sfx.laugh.play()
		for o in obs:
			var d: float = o[0] - z
			if o[2] == 0: o[3].position.y = absf(sin(t * 5)) * 0.25
			if d < 16 and d > 0 and not o[4]:
				var tip: String = ["KODOK — LOMPAT!", "PELEPAH — SLIDE!", "GEROBAK — MENGHINDAR!"][o[2]]
				if info.text != tip: info.text = tip; (sfx.frog if o[2] == 0 else sfx.warn).play()
				if auto:
					if o[2] == 2 and lane == o[1]: lane = 1 if o[1] <= 0 else 0
					if o[2] == 0 and lane == o[1] and d < 3: jump()
					if o[2] == 1 and d < 3: do_slide()
			if absf(d) < 0.6 and not o[4]:
				var same: bool = o[2] == 1 or absf(kid.position.x - o[1] * 2.0) < 1.1
				var safe: bool = (o[2] == 0 and y > 0.55) or (o[2] == 1 and slide > 0)
				if same and not safe: o[4] = true; stumble = 1.1; gap -= 1.5; sfx.hit.play()
		if gap <= 1.0: finish(false)
		elif z >= HOME: finish(true)
