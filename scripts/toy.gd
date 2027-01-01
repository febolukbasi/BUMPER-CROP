class_name Toy
## Builds every model in the game: recipes of rounded primitives merged into one vertex-coloured mesh.
## A recipe piece is [shape, colour, position, size, rotation_degrees?, round_or_taper?].
## Colours are hex strings, or "A"/"B"/"C" which are swapped for the owner's colours. A "*" prefix glows.

const SEG := 16
const RINGS := 9
const TOON := "
shader_type spatial;
uniform int pattern = 0;
uniform vec3 pattern_color : source_color = vec3(1.0);
uniform float shine = 0.35;
varying vec3 obj;
void vertex() { obj = VERTEX; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.25));
	if (UV.x > 0.5 && pattern > 0) {
		float p = 0.0;
		if (pattern == 1) p = step(abs(obj.x), 0.16);
		else if (pattern == 2) p = mod(floor(obj.x * 4.0 + 50.0) + floor(obj.z * 4.0 + 50.0) + floor(obj.y * 4.0 + 50.0), 2.0);
		else if (pattern == 3) p = step(length(fract(vec2(obj.x + obj.y, obj.z) * 2.6) - 0.5), 0.27);
		else if (pattern == 4) p = step(obj.z + 0.25 + 0.22 * abs(fract(obj.x * 2.5 + obj.y * 2.5) - 0.5) * 4.0, 0.0);
		else p = step(fract((obj.x + obj.z + obj.y) * 1.8), 0.4);
		c = mix(c, pattern_color, p);
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * (1.0 - COLOR.a) * 1.6 + c * rim * 0.3;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * ATTENUATION;
	float band = smoothstep(0.02, 0.1, nl) * 0.65 + smoothstep(0.5, 0.58, nl) * 0.35;
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += smoothstep(0.965, 0.98, dot(NORMAL, normalize(VIEW + LIGHT))) * shine * band * LIGHT_COLOR / PI;
}"
const OUTLINE := "
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 color : source_color = vec4(0.13, 0.08, 0.24, 1.0);
uniform float width = 0.03;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = color.rgb; }"

static var _cache := {}
static var _toon: ShaderMaterial
static var _flat: ShaderMaterial


static func material(outlined := true) -> ShaderMaterial:
	if not _toon:
		_flat = ShaderMaterial.new()
		_flat.shader = Shader.new()
		_flat.shader.code = TOON
		_toon = _flat.duplicate()
		_flat.set_shader_parameter("shine", 0.0)
		var line := ShaderMaterial.new()
		line.shader = Shader.new()
		line.shader.code = OUTLINE
		_toon.next_pass = line
	return _toon if outlined else _flat


static func free_cache() -> void:
	_cache.clear()
	_toon = null
	_flat = null


static func node(recipe: Array, colors := {}, outlined := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(recipe, colors)
	mi.material_override = material(outlined)
	return mi


static func mesh(recipe: Array, colors := {}) -> ArrayMesh:
	var key := hash([recipe, colors])
	if _cache.has(key):
		return _cache[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for p: Array in recipe:
		var name: String = p[1]
		var glow := name.begins_with("*")
		name = name.trim_prefix("*")
		var col: Color = colors[name] if colors.has(name) else Color(name)
		col.a = 0.0 if glow else 1.0
		var rot: Vector3 = p[4] if p.size() > 4 else Vector3.ZERO
		var xf := Transform3D(Basis.from_euler(rot * PI / 180.0), p[2])
		_piece(p[0], p[3], p[5] if p.size() > 5 else -1.0, xf, v, n, idx)
		while c.size() < v.size():
			c.append(col)
			uv.append(Vector2(1.0 if name == "A" else 0.0, 0.0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	if v.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_cache[key] = m
	return m


static func _piece(shape: String, size: Vector3, extra: float, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array) -> void:
	var base := v.size()
	var h := size * 0.5
	var ring := shape == "ring"
	# A rounded box or cylinder is a small sphere pulled apart, so normals stay smooth and outlines stay closed.
	var r := minf(h.x, minf(h.y, h.z))
	if shape == "box":
		r *= extra if extra >= 0.0 else 0.45
	elif shape == "cyl":
		r *= 0.35
	elif shape == "cone":
		r *= 0.2
	var longest := maxf(size.x, maxf(size.y, size.z))
	var seg := SEG * 2 if size.x > 3.0 and shape != "box" else (8 if longest < .4 else SEG)   # detail only where it shows
	var rings := 5 if longest < .4 else RINGS
	for i in rings + 1:
		for j in seg + 1:
			var ph := PI * i / rings
			var th := TAU * (j + 0.5) / seg
			var d := Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th))
			var pos: Vector3
			var nor := d
			if ring:
				ph = TAU * i / rings
				var out := Vector3(cos(th), 0, sin(th))
				nor = out * cos(ph) + Vector3.UP * sin(ph)
				pos = out * (h.x - h.y) + nor * h.y
				pos.z *= h.z / h.x
			elif shape == "ball":
				pos = d * h
				nor = (d / h).normalized()
			elif shape == "box":
				pos = d * r + Vector3(signf(d.x) * (h.x - r), signf(d.y) * (h.y - r), signf(d.z) * (h.z - r))
				if i == 0 or i == rings:
					pos.x = 0.0
					pos.z = 0.0
			else:
				var flat := Vector3(cos(th), 0, sin(th)) if sin(ph) > 0.001 else Vector3.ZERO
				pos = d * r + Vector3(flat.x * (h.x - r), signf(d.y) * (h.y - r), flat.z * (h.z - r))
				if shape == "cone":
					var t := lerpf(1.0, extra if extra >= 0.0 else 0.15, pos.y / size.y + 0.5)
					pos.x *= t
					pos.z *= t
			v.append(xf * pos)
			n.append((xf.basis * nor).normalized())
	for i in rings:
		for j in seg:
			var a := base + i * (seg + 1) + j
			var b := a + seg + 1
			if ring:
				idx.append_array([a, a + 1, b, a + 1, b + 1, b])
			else:
				idx.append_array([a, b, a + 1, a + 1, b, b + 1])
