shader_type sky;
// Stilisierter Himmel (Stil-Referenz art/concepts/con_style_reference_01.jpg):
// Farbverlauf, Comic-Wolken mit weichem Schatten, Sonne, großer Mond mit Schein, Sterne.

uniform vec3 top_color : source_color = vec3(0.18, 0.55, 0.92);
uniform vec3 horizon_color : source_color = vec3(0.66, 0.86, 0.97);
uniform vec3 bottom_color : source_color = vec3(0.05, 0.37, 0.48);
uniform vec3 cloud_color : source_color = vec3(1.0);
uniform vec3 cloud_shadow : source_color = vec3(0.72, 0.83, 0.94);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 moon_dir = vec3(0.0, -1.0, 0.0);
uniform vec3 moon_color : source_color = vec3(0.85, 0.9, 1.0);
uniform float night = 0.0;
uniform float cloud_time = 0.0;
uniform float cloud_cover = 0.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col = mix(horizon_color, top_color, smoothstep(0.0, 0.55, h));
	if (h < 0.0) { col = mix(horizon_color, bottom_color, smoothstep(0.0, -0.25, h)); }

	// Sterne
	if (night > 0.01 && h > 0.0) {
		vec2 suv = d.xz / (h + 0.25) * 60.0;
		float s = step(0.985, hash(floor(suv)));
		float tw = 0.6 + 0.4 * sin(TIME * 2.0 + hash(floor(suv) + 3.1) * 20.0);
		col += vec3(s * tw) * night * smoothstep(0.05, 0.35, h) * (1.0 - smoothstep(0.3, 0.9, length(fract(suv) - 0.5) * 2.0));
	}

	// Sonne + Schein
	float sd = dot(d, normalize(sun_dir));
	col += sun_color * (smoothstep(0.9990, 0.9993, sd) * 3.0 + pow(max(sd, 0.0), 60.0) * 0.35) * (1.0 - night);

	// Mond: große Scheibe mit sanften "Kratern" und blauem Schein
	vec3 md = normalize(moon_dir);
	float m = dot(d, md);
	float disk = smoothstep(0.9965, 0.9970, m);
	vec3 tangent = normalize(cross(md, vec3(0.0, 1.0, 0.01)));
	vec2 muv = vec2(dot(d, tangent), dot(d, cross(md, tangent))) * 60.0;
	float crater = smoothstep(0.55, 0.75, noise(muv * 1.5 + 4.0)) * 0.18;
	col = mix(col, moon_color * (1.15 - crater), disk * night);
	col += moon_color * pow(max(m, 0.0), 40.0) * 0.45 * night;

	// Comic-Wolken auf einer gedachten Wolkendecke
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.12) * 0.9 + vec2(cloud_time * 0.004, cloud_time * 0.0015);
		float n = fbm(uv);
		float th = 0.62 - cloud_cover * 0.22;
		float c = smoothstep(th, th + 0.04, n);
		float lit = smoothstep(th + 0.02, th + 0.16, fbm(uv + normalize(sun_dir.xz + vec2(0.001)) * 0.04 * (1.0 - night) + vec2(0.0, -0.03)));
		vec3 cc = mix(cloud_shadow, cloud_color, lit);
		// Mond- / Sonnenrand an den Wolken
		cc += (night > 0.5 ? moon_color : sun_color) * pow(max(night > 0.5 ? m : sd, 0.0), 12.0) * 0.35;
		col = mix(col, cc, c * smoothstep(0.0, 0.12, h));
	}
	COLOR = col;
}
