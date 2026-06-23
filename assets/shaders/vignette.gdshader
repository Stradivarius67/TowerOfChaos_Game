shader_type canvas_item;

// Виньетка (Задача графики A.7): мягкое затемнение краёв кадра — собирает
// композицию в один кадр поверх мира, под HUD. Центр прозрачен.

uniform float strength : hint_range(0.0, 1.0) = 0.42;
uniform float radius : hint_range(0.0, 1.5) = 0.82;

void fragment() {
	vec2 d = UV - vec2(0.5);
	float dist = length(d) * 1.41421356; // 0 в центре .. 1 в углу
	float v = smoothstep(radius, 1.0, dist) * strength;
	COLOR = vec4(0.02, 0.015, 0.03, v);
}
