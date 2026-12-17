extends SceneTree
## Offline scenery masters. Run with godot --headless --script res://art/performance/bake_grove.gd.
## One opaque vertex-colour surface per species. Same local pivots as the camp placements.
const OUT := "res://assets/optimized/grove/"
var st: SurfaceTool
var vertex_count := 0
var rng := RandomNumberGenerator.new()

func begin() -> void:
	vertex_count = 0
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

# Retain intact crowns rather than collapsing individual faces into spikes.
# The same vertices are shared by all distances.
var spans: Array[Vector2i] = []
func retain(start:int) -> void:
	spans.append(Vector2i(start,vertex_count))

func save_mesh(id: String) -> void:
	st.index()
	var arrays := st.commit_to_arrays()
	var mesh := ArrayMesh.new()
	var lods := {}
	if not spans.is_empty():
		var reduced := PackedInt32Array()
		for interval in spans:
			reduced.append_array(arrays[Mesh.ARRAY_INDEX].slice(interval.x,interval.y))
		lods[0.065 if id.begins_with("bush") else 0.125] = reduced
		spans.clear()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.94
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	print(id, " triangles ", mesh.surface_get_array_index_len(0)/3)
	if ResourceSaver.save(mesh, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Cannot save " + id)

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	vertex_count += 3
	var normal := (c-a).cross(b-a).normalized()
	st.set_normal(normal)
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	tri(a,b,c,color)
	tri(a,c,d,color)

func ring(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func shade(c: Color, amount: float) -> Color:
	return Color(c.r*amount,c.g*amount,c.b*amount)

func stem(a: Vector3,b: Vector3,r: float,end: float,tint: Color,sides:=6) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.FORWARD).normalized()
	var v := u.cross(axis)
	for i in sides:
		var p := u*cos(TAU*i/sides) + v*sin(TAU*i/sides)
		var q := u*cos(TAU*(i+1)/sides) + v*sin(TAU*(i+1)/sides)
		quad(a+p*r,a+q*r,b+q*end,b+p*end,shade(tint,rng.randf_range(0.82,1.08)))

func crown(center: Vector3, width: float, height: float, tint: Color, conifer:=false) -> void:
	var rim: Array[Vector3] = []
	var top := center + Vector3.UP*height
	var bottom := center - Vector3.UP*height*(0.1 if conifer else 0.4)
	var sides := 13 if conifer else 7
	for i in sides:
		var radius := width*rng.randf_range(0.68,1.2)
		var y := height*rng.randf_range(-0.15,0.17)
		rim.append(center + ring(TAU*i/sides)*radius + Vector3.UP*y)
	for i in sides:
		var a := rim[i]
		var b := rim[(i+1)%sides]
		var c := shade(tint,rng.randf_range(0.86,1.11))
		var lip := center.lerp((a+b)*0.5, 0.52 if conifer else 1.16) + Vector3.UP*height*(0.38 if conifer else 0.46)
		tri(a,b,lip,c)
		tri(a,lip,top,shade(c,1.12))
		tri(lip,b,top,shade(c,1.15))
		tri(b,a,bottom,shade(c,0.6))

func tree(id: String, height: float, width: float) -> void:
	begin()
	var birch := id.begins_with("birch")
	var pine := id == "pine_tree"
	var bark := Color("ded6bd") if birch else Color("70503d")
	var leaf := Color("639556") if birch else Color("377652")
	stem(Vector3.DOWN*0.03,Vector3.UP*height*0.92,0.185,0.045,bark,9)
	if birch:
		for i in 28:
			var y := rng.randf_range(0.1,4.4)
			var r := 0.195-0.14*y/(height*0.92)
			var pt := Vector3.UP*y
			var angle := rng.randf_range(0,TAU)
			tri(pt+ring(angle)*r,pt+ring(angle+0.9)*r,pt+ring(angle+0.32)*r+Vector3.UP*0.06,Color("483939"))
	retain(0)
	if pine:
		for i in 7:
			var start := vertex_count
			var h := 4.12+0.54*i
			var r := width*(1.0-i*0.119)
			crown(Vector3.UP*h,r,1.67-0.1*i,shade(Color("346959"),0.8+i*0.064),true)
			if i % 2 == 0: retain(start)
			for j in 6:
				var dir := ring(j*TAU/6.0+i)
				var edge := dir.cross(Vector3.UP)*r*0.29
				var center := Vector3.UP*h
				var tip := center+dir*r*1.12-Vector3.UP*0.17
				var ridge := center+dir*r*0.72+Vector3.UP*0.25
				tri(tip,center+edge,ridge,Color("3c7254"))
				tri(tip,ridge,center-edge,Color("305747"))
	else:
		for i in 11:
			var start := vertex_count
			var dir := ring(i*2.4)
			var h := maxf(4.5, height*(0.56+0.029*i))
			var center := Vector3.UP*h+dir*width*(0.62-0.036*i)
			stem(Vector3.UP*(h-1.6),center,0.071,0.023,shade(bark,0.89))
			crown(center,width*rng.randf_range(0.4,0.57),height*0.18,shade(leaf,rng.randf_range(0.77,1.14)))
			retain(start)
			crown(center+dir*0.7-Vector3.UP*0.32,width*0.32,0.81,shade(leaf,0.95))
	save_mesh(id)

func shrub(id: String, scale_factor: float) -> void:
	begin()
	for i in 7:
		var start := vertex_count
		var p := (ring(i*2.4)*0.41+Vector3.UP*rng.randf_range(0.22,0.62))*scale_factor
		crown(p,0.46*scale_factor,0.48*scale_factor,shade(Color("518547"),rng.randf_range(0.65,1.1)))
		if i<4: retain(start)
	save_mesh(id)

func tuft(flowers: bool) -> void:
	begin()
	for i in 24:
		var dir := ring(i*2.4)
		var base := dir*rng.randf_range(0.04,0.39)
		var tip := base+dir*0.09+Vector3.UP*rng.randf_range(0.13,0.36)
		var edge := ring(i*2.4+1.4)*0.023
		tri(base-edge,base+edge,tip,shade(Color("82a655"),rng.randf_range(0.55,1.17)))
		if flowers and i%3==0:
			var a := tip+Vector3.UP*0.08
			tri(base-edge*0.48,base+edge*0.48,a,Color("759140"))
			for j in 5:
				var p := a+ring(j*TAU/5.0)*0.045+Vector3.UP*0.019
				var wing := ring(j*TAU/5.0+1.57)*0.018
				tri(a,p-wing,p+wing,Color("ffc745") if i%2 else Color("f7ead8"))
	save_mesh("wildflowers" if flowers else "grass_clump")

func _initialize() -> void:
	rng.seed = 72661
	tree("pine_tree",8.4,2.1)
	tree("birch_a",7.5,2.16)
	tree("birch_b",6.65,1.94)
	tree("broadleaf_tree",7.6,2.8)
	shrub("bush_small",0.9)
	shrub("bush_large",1.35)
	tuft(false)
	tuft(true)
	quit()
