class_name Walker
extends RefCounted
## First-person walking around a build, at toy size: the player is a little
## under one block tall, so a one-block door fits and a house feels big inside.
## Pure movement rules (no input, no nodes) so they can be tested headless;
## WalkHud feeds in the controls and places the camera.
##
## Facing: yaw 0 looks toward -Z; forward() = (-sin yaw, 0, -cos yaw).
## `feet` is the bottom-center of the player in world space.

const RADIUS := 0.22
const HEIGHT := 0.9
const EYE := 0.72
const STEP := 0.55        # walks up half blocks and ramps without jumping
const SNAP_DOWN := 0.3    # stays glued to the ground walking down ramps
const SPEED := 2.6
const TURN_SPEED := 2.4
const JUMP := 5.0
const GRAVITY := 13.0
const FALL_LIMIT := -8.0
## Parts you can walk straight through.
const PASSABLE := ["door", "flower"]

var world: BuildWorld
var feet := Vector3.ZERO
var yaw := 0.0
var pitch := -0.08
var vel_y := 0.0
var on_floor := true
var spawn := Vector3.ZERO
var spawn_yaw := 0.0
## Total distance walked on the ground (drives footsteps and head bob).
var walked := 0.0


func _init(p_world: BuildWorld) -> void:
	world = p_world


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func right() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))


# ---------------------------------------------------------------- the world's shape

## How high the solid part of a cell reaches at world point p, measured from the
## cell's floor (0..1), or -1 when the cell is empty or can be walked through.
func solid_top(c: Vector3i, p: Vector2) -> float:
	if not world.blocks.has(c):
		return -1.0
	var d: Dictionary = world.blocks[c]
	var part: String = d["part"]
	if PASSABLE.has(part):
		return -1.0
	match part:
		"slab":
			return 0.5
		"ramp":
			# A ramp is high at its back and slopes down toward its front.
			var center := world.cell_to_pos(c)
			var a := int(d["rot"]) * PI / 2.0
			var downhill := Vector2(sin(a), cos(a))
			var t := clampf((p - Vector2(center.x, center.z)).dot(downhill), -0.5, 0.5)
			return 0.5 - t
	return 1.0


## Grid columns (x, z) that the player's footprint at pos touches.
func _columns(pos: Vector3) -> Array[Vector2i]:
	var h := world.size / 2.0
	var out: Array[Vector2i] = []
	for x in range(floori(pos.x - RADIUS + h), floori(pos.x + RADIUS + h) + 1):
		for z in range(floori(pos.z - RADIUS + h), floori(pos.z + RADIUS + h) + 1):
			if x >= 0 and z >= 0 and x < world.size and z < world.size:
				out.append(Vector2i(x, z))
	return out


## The point of column col closest to the player's center (where slopes are measured).
func _sample(col: Vector2i, pos: Vector3) -> Vector2:
	var h := world.size / 2.0
	return Vector2(clampf(pos.x, col.x - h, col.x - h + 1.0), clampf(pos.z, col.y - h, col.y - h + 1.0))


## True if the player's body at pos would be inside something solid
## (ignoring anything low enough to step onto).
func blocked(pos: Vector3) -> bool:
	for col in _columns(pos):
		var s := _sample(col, pos)
		for cy in range(maxi(0, floori(pos.y)), mini(BuildWorld.MAX_H - 1, floori(pos.y + HEIGHT)) + 1):
			var top := solid_top(Vector3i(col.x, cy, col.y), s)
			if top >= 0.0 and cy + top > pos.y + STEP and cy < pos.y + HEIGHT:
				return true
	return false


## The highest surface under the player at pos that is no higher than one step up.
## Returns -INF over empty sky.
func floor_at(pos: Vector3) -> float:
	var limit := pos.y + STEP
	var best := -INF
	if limit >= 0.0:
		var h := world.size / 2.0
		if absf(pos.x) <= h + RADIUS and absf(pos.z) <= h + RADIUS:
			best = 0.0
		elif Vector2(pos.x, pos.z).length() <= world.island_radius():
			best = -0.1
	for col in _columns(pos):
		var s := _sample(col, pos)
		for cy in range(mini(floori(limit), BuildWorld.MAX_H - 1), -1, -1):
			var top := solid_top(Vector3i(col.x, cy, col.y), s)
			if top >= 0.0 and cy + top <= limit + 0.001:
				best = maxf(best, cy + top)
				break
	return best


## True when something solid is overhead: under a roof, a bridge or a tree house.
func under_roof() -> bool:
	var h := world.size / 2.0
	var x := floori(feet.x + h)
	var z := floori(feet.z + h)
	if x < 0 or z < 0 or x >= world.size or z >= world.size:
		return false
	for cy in range(maxi(0, floori(feet.y + HEIGHT)), BuildWorld.MAX_H):
		if solid_top(Vector3i(x, cy, z), Vector2(feet.x, feet.z)) >= 0.0:
			return true
	return false


# ---------------------------------------------------------------- moving

## Puts the player just outside the build, on the side the camera was looking
## from (view_yaw is BuildWorld.yaw), facing the build.
func start(view_yaw: float) -> void:
	var center := Vector2.ZERO
	var reach := 0.0
	if not world.blocks.is_empty():
		var lo := Vector2(INF, INF)
		var hi := -lo
		for c in world.blocks:
			var p := world.cell_to_pos(c)
			lo = lo.min(Vector2(p.x, p.z))
			hi = hi.max(Vector2(p.x, p.z))
		center = (lo + hi) / 2.0
		reach = ((hi - lo) / 2.0 + Vector2(0.5, 0.5)).length()
	var limit := world.island_radius() - 0.6
	for turn in [0.0, PI / 2, -PI / 2, PI, PI / 4, -PI / 4, PI * 0.75, -PI * 0.75]:
		var a: float = view_yaw + turn
		var dir := Vector2(sin(a), cos(a))
		var d := minf(reach + 1.0, limit - 0.1)
		while d < 60.0:
			var p := center + dir * d
			if p.length() > limit:
				break
			var pos := Vector3(p.x, 0.0, p.y)
			var f := floor_at(pos)
			pos.y = f
			if f > -1.0 and not blocked(pos):
				_set_spawn(pos, atan2(dir.x, dir.y))
				return
			d += 0.5
	# Nowhere free to stand: drop in from above the middle.
	_set_spawn(Vector3(center.x, BuildWorld.MAX_H, center.y), view_yaw)


func _set_spawn(pos: Vector3, a: float) -> void:
	spawn = pos
	spawn_yaw = a
	respawn()


func respawn() -> void:
	feet = spawn
	yaw = spawn_yaw
	pitch = -0.08
	vel_y = 0.0
	on_floor = false


## Advances one tick. move.y walks forward (+) or back (-), move.x steps right (+)
## or left (-); turn > 0 turns right. Returns "jump", "land", "fell" or "".
func step(dt: float, move: Vector2, turn: float, jump: bool) -> String:
	var event := ""
	dt = minf(dt, 1.0 / 20.0)
	yaw -= turn * TURN_SPEED * dt
	var dir := forward() * move.y + right() * move.x
	if dir.length() > 1.0:
		dir = dir.normalized()
	var delta := dir * SPEED * dt
	if delta.length() > 0.0001:
		var before := feet
		if not _try_move(delta):
			if not _try_move(Vector3(delta.x, 0, 0)):
				_try_move(Vector3(0, 0, delta.z))
		if on_floor:
			walked += Vector2(feet.x - before.x, feet.z - before.z).length()

	if jump and on_floor:
		vel_y = JUMP
		on_floor = false
		event = "jump"
	var was_on_floor := on_floor
	vel_y -= GRAVITY * dt
	var ny := feet.y + vel_y * dt
	if vel_y > 0.0 and blocked(Vector3(feet.x, ny, feet.z)):
		vel_y = 0.0   # bumped a ceiling
		ny = feet.y
	var f := floor_at(feet)
	if ny <= f or (was_on_floor and vel_y <= 0.0 and feet.y - f <= SNAP_DOWN):
		if not was_on_floor and vel_y < -3.0:
			event = "land"
		feet.y = f
		vel_y = 0.0
		on_floor = true
	else:
		feet.y = ny
		on_floor = false
	if feet.y < FALL_LIMIT:
		respawn()
		event = "fell"
	return event


func _try_move(delta: Vector3) -> bool:
	var np := feet + delta
	if on_floor:
		var f := floor_at(np)
		if f > np.y:
			np.y = f   # step up onto a half block or ramp
	if blocked(np):
		return false
	feet = np
	return true
