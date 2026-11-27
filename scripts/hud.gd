extends Control
## 2D overlay: HUD, menus, announcer text and touch controls.

var g
var font: Font
const OL := Color(0.08, 0.06, 0.05)

func _ready() -> void:
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 1.0
	font = fv

func _process(_d: float) -> void:
	queue_redraw()

func txt(s: String, x: float, y: float, size: int, col: Color, align := "c", ol := 6, olc := OL) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var px := x - w / 2.0
	if align == "r":
		px = x - w
	elif align == "l":
		px = x
	var py := y + size * 0.36
	if ol > 0:
		draw_string_outline(font, Vector2(px, py), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ol, olc)
	draw_string(font, Vector2(px, py), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func ring(c: Vector2, r: float, col: Color, w := 3.0) -> void:
	draw_arc(c, r, 0, TAU, 40, col, w, true)

func _draw() -> void:
	if g == null:
		return
	var s: Vector2 = g.screen_size()
	if g.scene == "title":
		_title(s)
	elif g.scene == "select":
		_select(s)
	elif g.scene == "fight" and g.P1 != null:
		_fight(s)

func _title(s: Vector2) -> void:
	draw_rect(Rect2(0, 0, s.x, s.y * 0.38), Color(0, 0, 0, 0.35))
	txt("SUMMIT", s.x / 2, 70, 84, Color("#ffd23a"), "c", 14)
	txt("SMACKDOWN", s.x / 2, 150, 84, Color("#ff4a2a"), "c", 14)
	txt("A satirical 3D brawler. Every tyrant here is a buffoon.", s.x / 2, 205, 18, Color.WHITE, "c", 5)
	if g.frame % 50 < 34:
		txt("TAP TO START" if g.touch_mode else "PRESS ENTER", s.x / 2, s.y - 50, 32, Color.WHITE, "c", 7)
	txt("prototype v0.2 (3D)", s.x - 12, s.y - 14, 12, Color(0.7, 0.7, 0.7), "r", 0)

func _select(s: Vector2) -> void:
	var sel = g.sel
	var title := "CHOOSE YOUR FIGHTER"
	if sel.p1 >= 0:
		title = "CHOOSE YOUR OPPONENT" if sel.p2 < 0 else "GET READY!"
	draw_rect(Rect2(0, 0, s.x, 70), Color(0, 0, 0, 0.45))
	txt(title, s.x / 2, 36, 40, Color.WHITE, "c", 8)
	txt("< BACK", 20, 30, 18, Color(0.85, 0.85, 0.85), "l", 4)
	var n: int = g.CHARS.size()
	var cw := s.x / n
	for i in n:
		var d = g.CHARS[i]
		var x0 := i * cw
		var cur: bool = sel.cursor == i and sel.p2 < 0
		var r := Rect2(x0 + 10, s.y - 158, cw - 20, 88)
		draw_rect(r, Color(d.aura.r * 0.35, d.aura.g * 0.35, d.aura.b * 0.35, 0.85))
		var bc := Color("#ffd23a") if cur and g.frame % 20 < 10 else (Color.WHITE if cur else Color(1, 1, 1, 0.3))
		draw_rect(r, bc, false, 4.0 if cur else 2.0)
		txt(d.name, r.position.x + r.size.x / 2, r.position.y + 20, 26, Color.WHITE, "c", 6)
		txt(d.title, r.position.x + r.size.x / 2, r.position.y + 45, 14, Color("#ffd23a"), "c", 4)
		txt("S: " + d.sp_name, r.position.x + r.size.x / 2, r.position.y + 63, 12, Color(0.9, 0.9, 0.9), "c", 3)
		txt("SUPER: " + d.su_name, r.position.x + r.size.x / 2, r.position.y + 78, 12, Color(0.9, 0.9, 0.9), "c", 3)
		if sel.p1 == i:
			draw_rect(Rect2(x0 + 14, 84, 52, 26), Color("#3fa9ff"))
			txt("1P", x0 + 40, 97, 18, Color.WHITE, "c", 0)
		if sel.p2 == i:
			draw_rect(Rect2(x0 + cw - 66, 84, 52, 26), Color("#ff5a4a"))
			txt("CPU", x0 + cw - 40, 97, 18, Color.WHITE, "c", 0)
	txt("CPU:", s.x / 2 - 180, s.y - 42, 16, Color(0.85, 0.85, 0.85), "r", 3)
	for i in g.DIFFS.size():
		var r: Rect2 = g.diff_rect(i)
		var on: bool = g.sel.diff == i
		draw_rect(r, Color("#ffd23a") if on else Color(0, 0, 0, 0.55))
		draw_rect(r, Color.WHITE, false, 2.0)
		txt(g.DIFFS[i].n, r.position.x + r.size.x / 2, r.position.y + r.size.y / 2, 18, Color.BLACK if on else Color.WHITE, "c", 0)

func _fight(s: Vector2) -> void:
	var game = g.game
	var bw: float = min(380.0, s.x / 2 - 120)
	var by := 26.0
	var bh := 22.0
	for f in [g.P1, g.P2]:
		var left: bool = f.side == 0
		var x0: float = 78.0 if left else s.x - 78.0 - bw
		draw_rect(Rect2(x0 - 4, by - 4, bw + 8, bh + 8), Color(0, 0, 0, 0.55))
		var pct: float = f.hp / g.MAXHP
		var rp: float = f.red_hp / g.MAXHP
		if left:
			draw_rect(Rect2(x0 + bw * (1 - rp), by, bw * rp, bh), Color("#b01818"))
		else:
			draw_rect(Rect2(x0, by, bw * rp, bh), Color("#b01818"))
		var low := pct < 0.3
		var c1 := Color("#ff4a2a") if low else Color("#ffc21a")
		var c2 := Color("#ffb0a0") if low else Color("#fff6a0")
		var hr := Rect2(x0 + bw * (1 - pct), by, bw * pct, bh) if left else Rect2(x0, by, bw * pct, bh)
		draw_rect(hr, c1)
		draw_rect(Rect2(hr.position, Vector2(hr.size.x, bh * 0.38)), c2)
		draw_rect(Rect2(x0, by, bw, bh), Color.WHITE, false, 2.0)
		var px := 40.0 if left else s.x - 40.0
		draw_circle(Vector2(px, by + 12), 30, Color(f.def.aura.r * 0.4, f.def.aura.g * 0.4, f.def.aura.b * 0.4))
		ring(Vector2(px, by + 12), 30, Color("#3fa9ff") if left else Color("#ff5a4a"), 3)
		txt(f.def.name.substr(0, 1), px, by + 12, 34, Color.WHITE, "c", 5)
		txt(f.def.name, x0 if left else x0 + bw, by + bh + 16, 20, Color.WHITE, "l" if left else "r", 4)
		for i in 2:
			var cx: float = (x0 + bw - 12 - i * 20) if left else (x0 + 12 + i * 20)
			draw_circle(Vector2(cx, by + bh + 16), 6, Color("#ffd23a") if i < f.wins else Color("#333333"))
			ring(Vector2(cx, by + bh + 16), 6, OL, 2)
		var mw := 210.0
		var mx: float = 24.0 if left else s.x - 24.0 - mw
		var my := s.y - 30
		draw_rect(Rect2(mx - 3, my - 3, mw + 6, 16), Color(0, 0, 0, 0.6))
		var full: bool = f.meter >= 100
		var mc := Color.WHITE if (full and g.frame % 20 < 10) else Color("#c06bff")
		var mwid: float = mw * f.meter / 100.0
		draw_rect(Rect2(mx if left else mx + mw - mwid, my, mwid, 10), mc)
		draw_rect(Rect2(mx, my, mw, 10), Color.WHITE, false, 1.5)
		txt("SUPER READY" if full else "POWER", mx if left else mx + mw, my - 12, 14, Color("#ffd23a") if full else Color(0.85, 0.85, 0.85), "l" if left else "r", 3)
		if f.combo_t > 0 and f.combo_show >= 2:
			var a: float = min(1.0, f.combo_t / 20.0)
			txt(str(f.combo_show) + " HITS", 30.0 if left else s.x - 30.0, 170, 40, Color(1, 0.82, 0.23, a), "l" if left else "r", 7, Color(OL, a))
			txt("COMBO", 30.0 if left else s.x - 30.0, 204, 20, Color(1, 1, 1, a), "l" if left else "r", 4, Color(OL, a))
	# timer
	var tr := Rect2(s.x / 2 - 34, 14, 68, 52)
	draw_rect(tr, Color(0, 0, 0, 0.6))
	draw_rect(tr, Color("#ffd23a"), false, 2.0)
	var secs := "%02d" % int(ceil(game.timer / 60.0))
	txt(secs, s.x / 2, 40, 40, Color("#ff5a4a") if (game.timer < 600 and g.frame % 30 < 15) else Color.WHITE, "c", 5)
	_controls(s)
	if game.cutin != null:
		_cutin(s)
	if game.phase == "intro":
		if game.t < 70:
			var fin: bool = g.P1.wins == 1 and g.P2.wins == 1
			txt("FINAL ROUND" if fin else "ROUND " + str(game.round), s.x / 2, s.y * 0.38, 72, Color.WHITE, "c", 10)
		else:
			txt("FIGHT!", s.x / 2, s.y * 0.38, 96, Color("#ffd23a"), "c", 12)
	elif game.phase == "ko":
		if game.t < 140:
			if game.time:
				txt("TIME UP", s.x / 2, s.y * 0.38, 80, Color("#ff4a2a"), "c", 10, Color.WHITE)
			else:
				txt("K.O.", s.x / 2, s.y * 0.38, 120, Color("#ff4a2a"), "c", 12, Color.WHITE)
		else:
			var w = game.winner
			txt((w.def.name + " WINS") if w != null else "DRAW", s.x / 2, s.y * 0.34, 64, Color.WHITE, "c", 10)
			if w != null and w.hp >= g.MAXHP:
				txt("PERFECT", s.x / 2, s.y * 0.34 + 56, 36, Color("#ffd23a"), "c", 7)
	elif game.phase == "matchEnd":
		game.t += 1
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.55))
		var w = game.winner
		var you: bool = w == g.P1
		txt("YOU WIN!" if you else "YOU LOSE", s.x / 2, 130, 84, Color("#ffd23a") if you else Color("#ff5a4a"), "c", 12)
		var quotes := {"mao": "\"My little book has many more pages.\"", "stalin": "\"I have a five-year plan for your face.\"",
			"hitler": "\"...I need to go lie down.\"", "churchill": "\"Never have so many been slapped by so few.\""}
		txt(quotes[w.def.id], s.x / 2, 230, 24, Color.WHITE, "c", 5)
		if game.t > 40 and g.frame % 40 < 28:
			txt("TAP TO CONTINUE" if g.touch_mode else "PRESS ENTER", s.x / 2, s.y - 70, 26, Color("#8fd3ff"), "c", 6)
	if g.paused:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.6))
		txt("PAUSED", s.x / 2, s.y / 2 - 20, 72, Color.WHITE, "c", 10)
		txt("Tap the timer to resume" if g.touch_mode else "Press Esc to resume", s.x / 2, s.y / 2 + 40, 22, Color(0.85, 0.85, 0.85), "c", 4)

func _cutin(s: Vector2) -> void:
	var c = g.game.cutin
	var k: float = 1.0 - c.t / 48.0
	var d = c.f.def
	var slide: float = min(1.0, k * 4.0)
	var off: float = (-s.x if c.f.side == 0 else s.x) * (1.0 - slide)
	var y0 := s.y * 0.68
	var pts := PackedVector2Array([Vector2(off - 40, y0 - 50), Vector2(off + s.x + 80, y0 - 70), Vector2(off + s.x + 40, y0 + 50), Vector2(off - 80, y0 + 70)])
	draw_colored_polygon(pts, Color(d.aura, 0.88))
	txt(d.su_name.to_upper(), s.x / 2 + off, y0 - 8, 50, Color.WHITE, "c", 9)
	txt("SUPER MOVE", s.x / 2 + off, y0 + 36, 22, Color("#ffd23a"), "c", 5)

func _controls(s: Vector2) -> void:
	if not g.touch_mode:
		return
	var pc: Vector2 = g.pad_center()
	draw_circle(pc, 82, Color(0, 0, 0, 0.3))
	ring(pc, 82, Color(1, 1, 1, 0.45), 3)
	for i in 4:
		var a := i * PI / 2
		var tip := pc + Vector2(cos(a), sin(a)) * 70
		var b1 := pc + Vector2(cos(a + 0.25), sin(a + 0.25)) * 48
		var b2 := pc + Vector2(cos(a - 0.25), sin(a - 0.25)) * 48
		draw_colored_polygon(PackedVector2Array([tip, b1, b2]), Color(1, 1, 1, 0.4))
	var kp: Vector2 = pc
	if g.tpad.active:
		kp += Vector2(g.tpad.dx, g.tpad.dy) * 0.6
	draw_circle(kp, 30, Color(1, 1, 1, 0.45))
	for b in g.buttons():
		var on: bool = g.tbtn[b.n]
		var col: Color = b.col
		if b.n == "su" and g.P1.meter < 100:
			col = Color(0.35, 0.35, 0.35)
		col.a = 0.85 if on else 0.5
		draw_circle(b.p, b.r, col)
		ring(b.p, b.r, Color(OL, 0.8), 3)
		txt(b.label, b.p.x, b.p.y, 12 if b.n == "su" else 26, Color.WHITE, "c", 4)
