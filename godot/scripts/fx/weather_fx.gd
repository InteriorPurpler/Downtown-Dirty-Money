## WeatherFx — дождевые струи поверх экрана шейдером: вся работа на видеокарте.
## Раньше каждая из ~380 капель была отдельной линией, которую GDScript пересчитывал и рисовал каждый кадр.
## Вид как в index.html: струи 10–22 px, наклон по ветру, скорость 900–1300 px/с, плотность ∝ силе дождя.
class_name WeatherFx
extends RefCounted

const SHADER := """
shader_type canvas_item;
uniform float t;
uniform float k;
uniform float wind;
uniform vec2 view;
uniform vec4 tint;
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	vec2 px = UV * view;
	float a = 0.0;
	for (int L = 0; L < 2; L++) {
		float fl = float(L);
		float cw = 11.0 + fl * 3.0;
		float u = px.x - px.y * wind + 4000.0;
		float col = floor(u / cw);
		float s = col * 1.731 + fl * 91.7;
		if (h1(s + 5.0) > k) continue;
		float speed = 900.0 + 400.0 * h1(s + 1.0);
		float period = 380.0 + 260.0 * h1(s + 2.0);
		float len = 10.0 + 12.0 * h1(s + 3.0);
		float xc = (h1(s + 4.0) * 0.6 + 0.2) * cw;
		float line = clamp(1.0 - abs(mod(u, cw) - xc), 0.0, 1.0);
		float y = mod(px.y - t * speed + h1(s + 6.0) * period, period);
		a = max(a, line * step(y, len));
	}
	COLOR = vec4(tint.rgb, tint.a * a);
}
"""

static var _mat: ShaderMaterial
static var _t := 0.0
static var _last_ms := 0

static func draw_rain(k: float, wind: float) -> void:
	if _mat == null:
		var sh := Shader.new(); sh.code = SHADER
		_mat = ShaderMaterial.new(); _mat.shader = sh
	var now := Time.get_ticks_msec()
	var dt := clampf((now - _last_ms) / 1000.0, 0.0, 0.05)
	_last_ms = now
	# капли летят только в игре, меню и диалоге (на паузе и в кинематографе смерти застывают)
	if G.game_state == "playing" or G.game_state == "menu" or G.game_state == "dialog":
		_t += dt
	_mat.set_shader_parameter("t", _t)
	_mat.set_shader_parameter("k", clampf(k, 0.0, 1.0))
	_mat.set_shader_parameter("wind", wind)
	_mat.set_shader_parameter("view", Vector2(G.view_w, G.view_h))
	_mat.set_shader_parameter("tint", Color(190 / 255.0, 210 / 255.0, 240 / 255.0, 0.18 + 0.22 * k))
	G.ctx.draw_shader_rect(_mat, 0, 0, G.view_w, G.view_h)
