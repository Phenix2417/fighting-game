extends RefCounted
## Fighter state. Positions are in "arcade pixels" (stage 0..1600, y up from floor);
## main.gd converts to 3D units when placing the model.

const STAGE_W := 1600.0
const MAXHP := 1000.0

var def: Dictionary
var side := 0
var meter := 0.0
var wins := 0
var x := 0.0
var y := 0.0
var vx := 0.0
var vy := 0.0
var facing := 1
var hp := MAXHP
var red_hp := MAXHP
var state := "intro"
var st := 0
var atk = null
var atk_key := ""
var atk_id := 0
var atk_hit := false
var stun := 0
var combo := 0
var combo_show := 0
var combo_t := 0
var sp_cd := 0
var anim := 0
var crouching := false
var hold_back := false
var flash := 0
var last_hit_key = null
var lie := 0
var landed := false
var dead := false
var prev := {}
var s_landed := 0
var model: Dictionary = {}
var spin := 0.0

func _init(d: Dictionary, s: int) -> void:
	def = d
	side = s
	reset()

func reset() -> void:
	x = STAGE_W / 2.0 + (-170.0 if side == 0 else 170.0)
	y = 0.0
	vx = 0.0
	vy = 0.0
	facing = 1 if side == 0 else -1
	hp = MAXHP
	red_hp = MAXHP
	state = "intro"
	st = 0
	atk = null
	atk_key = ""
	atk_id = 0
	atk_hit = false
	stun = 0
	combo = 0
	combo_show = 0
	combo_t = 0
	sp_cd = 0
	anim = 0
	crouching = false
	hold_back = false
	flash = 0
	last_hit_key = null
	lie = 0
	landed = false
	dead = false
	prev = {"left": false, "right": false, "up": false, "down": false, "lp": false, "hk": false, "sp": false, "su": false}
	s_landed = 0
	spin = 0.0
