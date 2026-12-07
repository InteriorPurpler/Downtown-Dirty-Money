## Ent — классы сущностей и их конструкторы (makeCar, makePlayer, makePed из index.html).
class_name Ent
extends RefCounted

const UMBRELLAS := ['#e53935', '#1e88e5', '#212121', '#fdd835', '#8e24aa', '#43a047', '#f4511e', '#546e7a']

class Car extends Obj:
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var angle := 0.0
	var type := "sedan"
	var color := "#ffffff"
	var hp := 100.0
	var maxHp := 100.0
	var len := 48.0
	var wid := 23.0
	var driver = null
	var ai = null
	var aiData = null
	var wrecked := false
	var steerVis := 0.0
	var drift := 0.0
	var brakeLight := 0.0
	var crashCd := 0.0
	var stuckT := 0.0
	var smokeT := 0.0
	var speed := 0.0
	var brakeT := 0.0
	var lightPhase := 0.0
	var shape = null
	var dmg = null
	var pvx = null
	var pvy = null
	var lastPlayerHit = null
	var ambulance := false
	var stationCar := false
	var cop = null
	var door := 0.0
	var doorHold := 0.0
	var doorSide := 0
	var hitCd := 0.0
	var missionCar := false
	var occupant = null
	var racer = null
	var redLight := false
	var remove := false
	var stopping := false

class Ped extends Obj:
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var vz := 0.0
	var z := 0.0
	var angle := 0.0
	var r := 11.0
	var walkPhase := 0.0
	var animSpeed := 0.0
	var state := "walk"
	var target = null
	var stateT := 0.0
	var threatX := 0.0
	var threatY := 0.0
	var downT := 0.0
	var dead := false
	var fallAngle := 0.0
	var fallT := 0.0
	var getUpAt := 3.0
	var pose := 0
	var bloodT := 0.0
	var moveAng := 0.0
	var bubble = null
	var bubbleT := 0.0
	var skin := "#f1c27d"
	var shirt := "#8e44ad"
	var pants := "#2c3e50"
	var hair := "#2d1f14"
	var cap := false
	var speed := 50.0
	var panicSpeed := 140.0
	var chatterT := 10.0
	var umbrella = null
	var cop := false
	var gang = null
	var car = null
	var gunT := 0.0
	var shootCd := 0.0
	var aggro := false
	var burnT := 0.0
	var burnByPlayer := false
	var charred := false
	var hijacked := false
	var missionCrew := false
	var sayT := 0.0
	var idleT := 0.0
	var stuck := 0.0
	var detourT := 0.0
	var detourS := 0
	var diveT := 0.0
	var diveA := 0.0
	var los := false
	var losT := 0.0
	var mode = null
	var home = null
	var post = null
	var tgt = null
	var wander = null
	var warPt = null
	var warSide = null
	var deployed := false
	var alive := true
	var homeCar = null
	var strafe := 1
	# игрок
	var health := 100.0
	var armor := 0.0
	var lastDmg := -99.0
	var punchT := 0.0
	var punchCd := 0.0
	var anim = null
	var weapon := "fists"
	var ammo := {}
	var wCd := 0.0
	var swingT := 0.0
	var swingDur := 0.2
	var throwT := 0.0
	var wSwitchT := 0.0
	var panicCd := 0.0
	var spin := 0.0
	var trigHeld := false
	var recoil := 0.0
	var driveT := 0.0
	var driveAng := 0.0
	var noDriveHintT := 0.0
	var handsUp := 0.0
	var bag := false

class Bld extends Obj:
	var x := 0.0
	var y := 0.0
	var w := 0.0
	var h := 0.0
	var color := "#888888"
	var hgt := 1
	var details := []
	var tiers := []
	var plain := false
	var frame := false
	var booth := false
	var gasShop := false
	var hospital := false
	var station := false
	var shop := false
	var door := 0.0
	var doorX := 0.0
	var doorY := 0.0

class Prop extends Obj:
	var type := ""
	var x := 0.0
	var y := 0.0
	var alive := true
	var r := 6.0
	var rot := 0.0
	var tl = null
	var vx := 0.0
	var vy := 0.0

static func make_bld(d: Dictionary) -> Bld:
	var b := Bld.new()
	b.fill(d)
	return b

static func make_car(x: float, y: float, angle: float, type: String, color = null) -> Car:
	var t: Dictionary = G.CAR_TYPES[type]
	var c := Car.new()
	c.x = x; c.y = y; c.angle = angle; c.type = type
	c.color = color if color != null else U.choice(G.CAR_COLORS)
	c.hp = t.hp; c.maxHp = t.hp; c.len = t.len; c.wid = t.wid
	c.lightPhase = U.rand(0, 10)
	return c

static func make_player() -> Ped:
	var p := Ped.new()
	p.x = G.WORLD / 2; p.y = G.WORLD / 2; p.angle = -PI / 2; p.r = 12
	p.state = 'foot'; p.moveAng = -PI / 2
	p.health = 100; p.lastDmg = -99
	p.weapon = 'pistol'; p.ammo = { "fists": INF, "pistol": 90 }; p.armor = 0
	p.swingDur = 0.2
	p.skin = '#f1c27d'; p.shirt = '#8e44ad'; p.pants = '#2c3e50'; p.hair = '#f1c40f'; p.cap = true
	return p

static func make_ped(x: float, y: float) -> Ped:
	var c: Dictionary = U.choice(G.PED_COLORS)
	var p := Ped.new()
	p.x = x; p.y = y; p.angle = U.rand(0, TAU); p.r = 11
	p.walkPhase = U.rand(0, TAU)
	p.state = 'walk'
	p.skin = U.choice(G.SKINS); p.shirt = c.shirt; p.pants = c.pants; p.hair = U.choice(G.HAIRS); p.cap = randf() < 0.25
	p.speed = U.rand(38, 58); p.panicSpeed = U.rand(125, 165); p.chatterT = U.rand(4, 20)
	p.umbrella = U.choice(UMBRELLAS) if randf() < 0.5 else null
	return p
