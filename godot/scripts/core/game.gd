## G — общее состояние игры (глобальные переменные из index.html) и константы.
## Механики живут в отдельных скриптах-автозагрузках (City, Cars, Police, Weapons, Missions …),
## а здесь только данные, которыми они обмениваются.
extends Node

# ================= КОНСТАНТЫ =================
const VERSION := "v3.0.0-test"
const WORLD := 2880.0
const ROAD := 120.0
const BLOCK := 240.0
const PITCH := ROAD + BLOCK
const CELLS := 8   # WORLD / PITCH
const BLD_COLORS := ['#a1887f','#90a4ae','#bcaaa4','#78909c','#8d6e63','#aab7b8','#b2bec3','#dfe6e9','#fab1a0','#e17055','#81ecec','#74b9ff','#a29bfe','#ffeaa7','#fdcb6e','#e84393','#55efc4','#ff7675','#d63031','#636e72']
const CAR_TYPES := {
	"sedan":  { "len": 48, "wid": 23, "accel": 300, "max": 340, "grip": 8.0, "turn": 2.7, "hp": 110, "brake": 430 },
	"sport":  { "len": 46, "wid": 22, "accel": 430, "max": 480, "grip": 7.0, "turn": 3.1, "hp": 85,  "brake": 490 },
	"van":    { "len": 56, "wid": 25, "accel": 230, "max": 290, "grip": 6.5, "turn": 2.2, "hp": 180, "brake": 390 },
	"taxi":   { "len": 48, "wid": 23, "accel": 310, "max": 350, "grip": 8.0, "turn": 2.7, "hp": 110, "brake": 430 },
	"police": { "len": 48, "wid": 23, "accel": 380, "max": 440, "grip": 8.5, "turn": 3.0, "hp": 130, "brake": 470 },
}
const CAR_COLORS := ['#e74c3c','#3498db','#f39c12','#2ecc71','#e67e22','#9b59b6','#ecf0f1','#1abc9c','#fd79a8','#fdcb6e','#00cec9','#d63031','#ffffff','#ff7675']
const PED_COLORS := [
	{ "shirt": '#e74c3c', "pants": '#2c3e50' }, { "shirt": '#3498db', "pants": '#7f8c8d' },
	{ "shirt": '#2ecc71', "pants": '#34495e' }, { "shirt": '#f39c12', "pants": '#2c3e50' },
	{ "shirt": '#ecf0f1', "pants": '#e74c3c' }, { "shirt": '#9b59b6', "pants": '#ecf0f1' },
	{ "shirt": '#1abc9c', "pants": '#2c3e50' }, { "shirt": '#fd79a8', "pants": '#34495e' },
	{ "shirt": '#fdcb6e', "pants": '#7f8c8d' }, { "shirt": '#00cec9', "pants": '#2c3e50' },
]
const SKINS := ['#f1c27d', '#e0ac69', '#c68642', '#8d5524', '#ffdbac']
const HAIRS := ['#2d1f14', '#4a2f1b', '#000000', '#6b4f2a', '#b0b0b0', '#e74c3c']
const MILESTONES := [1000, 3000, 6000, 12000, 25000, 50000]
const ROOF_COLORS := ['#8e9aa6', '#7d8691', '#a39e93', '#6f6a64', '#9c8f80', '#5f6b75', '#b0a999', '#7a6f66', '#8b6f5c', '#6b7b6e', '#84786b', '#9aa3a0']
const D_GRAY := 1.7
const D_RED := 4.6
const D_BLACK := 5.15
const D_RESPAWN := 6.4
const TL_CYCLE := 15.0
const TL_COL := { "g": "60,255,120", "y": "255,200,40", "r": "255,50,40" }

# ================= СОСТОЯНИЕ =================
var view_w := 1280.0
var view_h := 720.0
var dpr := 1.0
var game_state := "menu"

var buildings: Array = []
var props: Array = []
var cars: Array = []
var peds: Array = []
var particles: Array = []
var pickups: Array = []
var bullets: Array = []
var floaters: Array = []
var pending_booms: Array = []
var hydrants: Array = []
var car_parts: Array = []
var blocks: Array = []
var overlays: Array = []
var tl_map := {}
var roadblocks: Array = []
var projectiles: Array = []
var flames: Array = []
var fires: Array = []
var crates: Array = []
var crate_t := 0.0

var hospital = null
var station = null
var shop = null
var garage = null
var bank = null

var player = null
var cam := { "x": 0.0, "y": 0.0, "shake": 0.0, "zoom": 1.0, "rot": 0.0 }
var death = null
var respawn = null
var time_scale := 1.0

var money := 0
var wanted := 0
var crime_cd := 0.0
var decay_t := 0.0
var busted_meter := 0.0
var cop_spawn_t := 0.0
var combo := { "count": 0, "timer": 0.0, "mult": 1 }
var time := 0.0
var play_time := 0.0
var hint_t := 0.0
var stats = null
var milestones_hit := {}

# слои отрисовки (C2D)
var ctx: C2D            # основной экран
var ground: C2D         # статичная земля города (рисуется один раз)
var skids: C2D          # следы шин (накапливаются)
