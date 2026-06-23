shader_type canvas_item;

// Палитра-грейд окружения (Задача графики A.1): мягкий 3-стоп gradient-map
// вместо грубого multiply-тинта. Тень уводится в холод, света — в тепло
// (hue-shift по методичке палитр), mid-тон ≈ исходный → детали тайлов НЕ
// «плющатся». Биом задаёт три цвета рампы и силу; LevelView ставит их в setup.

uniform vec3 shadow_color : source_color = vec3(0.18, 0.20, 0.30);
uniform vec3 mid_color : source_color = vec3(0.5, 0.5, 0.5);
uniform vec3 high_color : source_color = vec3(0.95, 0.92, 0.82);
uniform float grade_strength : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 base = tex.rgb * COLOR.rgb;
	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 ramp = (lum < 0.5)
		? mix(shadow_color, mid_color, lum * 2.0)
		: mix(mid_color, high_color, (lum - 0.5) * 2.0);
	vec3 graded = mix(base, ramp, grade_strength);
	COLOR = vec4(graded, tex.a * COLOR.a);
}
