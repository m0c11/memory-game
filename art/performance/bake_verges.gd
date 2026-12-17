extends SceneTree
## Offline only. Run with godot --script res://art/performance/bake_verges.gd using a graphics driver.
## Save editable patches of meadow between the actual path and building footprints.
const OUT := "res://assets/optimized/grove/"
const SCENE := "res://scenes/venevitino/foliage/groundcover.tscn"
const CELL := 12
const STEP := 0.2
var mask := Image.create_empty(900,1200,false,Image.FORMAT_R8)
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
var patches := FastNoiseLite.new()
var meadow := Node3D.new()
var totals := {}

func xz(v:Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func clear_area(node:Node3D, half_size:Vector2, offset:=Vector2.ZERO) -> void:
	var axis := xz(node.basis.x).normalized()
	var center := xz(node.position) + offset.rotated(axis.angle())
	var half := half_size * xz(node.scale)
	var radius := ceili(half.length()/STEP)+1
	var mid := Vector2i(center/STEP)
	for y in range(maxi(0,mid.y-radius), mini(mask.get_height(),mid.y+radius+1)):
		for x in range(maxi(0,mid.x-radius), mini(mask.get_width(),mid.x+radius+1)):
			var d := (Vector2(x,y)+Vector2(0.5,0.5))*STEP-center
			if absf(d.dot(axis)) <= half.x and absf(d.cross(axis)) <= half.y:
				mask.set_pixel(x,y,Color.WHITE)

func prepare_mask() -> void:
	var paths:Node3D = load("res://scenes/venevitino/paths.tscn").instantiate()
	for tile in paths.get_children():
		clear_area(tile,Vector2(2.02,2.32))
	paths.free()
	for wing in ["west_cabins","east_cabins","public_spaces","collectibles/placements"]:
		var site:Node3D = load("res://scenes/venevitino/"+wing+".tscn").instantiate()
		for n in site.get_children():
			var id := str(n.name)
			if id.begins_with("Cabin"):
				clear_area(n,Vector2(2.8,3.8))
				clear_area(n,Vector2(1.7,1.9),Vector2(0,4.6))
			elif id.begins_with("Building") or id=="Bathhouse":
				clear_area(n,Vector2(3.82,2.39))
			elif id.ends_with("Shelter"):
				clear_area(n,Vector2(3.4,4.4))
			elif id.ends_with("Surface"):
				var surface:MeshInstance3D = n.find_children("*","MeshInstance3D",true,false)[0]
				clear_area(n,xz(surface.get_aabb().size)*0.5+Vector2.ONE*0.5)
			elif id=="Reservoir" or id=="TowerShaft":
				clear_area(n.get_node("Shape"),Vector2(6.5,7) if id=="Reservoir" else Vector2.ONE)
			elif id=="Parking":
				clear_area(n,Vector2(8,5.5))
			elif id=="PierRamp":
				clear_area(n,Vector2(5,2))
			elif wing=="collectibles/placements":
				for item in n.get_children():
					clear_area(item,Vector2(0.85,0.85))
		site.free()

func ring(a:float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func point(p:Vector3,c:Color) -> void:
	st.set_normal(Vector3.UP)
	st.set_color(c)
	st.add_vertex(p)

func plant(flowers:bool) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (5 if flowers else 4):
		var root := ring(i*2.4)*rng.randf_range(0.14,0.47)
		var green := Color("78a944").lerp(Color("becf6f"),rng.randf())
		for j in 6:
			var dir := ring(j*2.4+i)
			var base := root+dir*rng.randf_range(0.015,0.10)
			var edge := dir.cross(Vector3.UP)*rng.randf_range(0.016,0.037)
			var tip := base+dir*rng.randf_range(0.05,0.15)+Vector3.UP*rng.randf_range(0.17,0.39)
			point(base-edge,Color("284321"))
			point(base+edge,Color("345627"))
			point(tip,green)
		if flowers:
			var top := root+Vector3.UP*rng.randf_range(0.35,0.49)+ring(i)*0.08
			var edge := ring(i+1.5)*0.015
			point(root-edge,Color("324525"))
			point(root+edge,Color("324525"))
			point(top,Color("9cb653"))
			var petal:Color = [Color("fff2da"),Color("ffb331"),Color("c6afff")][i%3]
			for j in 6:
				var p := top+ring(j*TAU/6.0)*0.066+Vector3.UP*rng.randf_range(0.018,0.043)
				var side := ring(j*TAU/6.0+1.57)*0.026
				point(top,Color("ffbd39"))
				point(p-side,petal)
				point(p+side,petal)
	# Keep every flower and reduce grass blade count at subpixel sizes.
	var mesh := ArrayMesh.new()
	var arrays := st.commit_to_arrays()
	var lods := {}
	var indices := PackedInt32Array()
	for i in arrays[Mesh.ARRAY_VERTEX].size(): indices.append(i)
	arrays[Mesh.ARRAY_INDEX] = indices
	for step in [2,3]:
		var light := PackedInt32Array()
		for i in range(0,indices.size(),3):
			var blade: int = (i/3) % (13 if flowers else 6)
			if blade>=6 or blade%step==0: light.append_array(indices.slice(i,i+3))
		lods[0.026 if step==2 else 0.054] = light
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/venevitino/verge.gdshader")
	mesh.surface_set_material(0,mat)
	var path := OUT+("bloom" if flowers else "sward")+".res"
	if ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error(path)
	return load(path)

func batch(cell:Vector2i,kind:String,mesh:Mesh,poses:Array) -> void:
	if poses.is_empty(): return
	totals[kind] = totals.get(kind,0)+poses.size()
	var node := MultiMeshInstance3D.new()
	node.name = "%s_%02d_%02d" % [kind,cell.x,cell.y]
	node.position = Vector3(cell.x+0.5,0,cell.y+0.5)*CELL
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 20
	node.visibility_range_end_margin = 1.0
	node.set_meta("render_distance",20.0)
	node.set_meta("plant_count",poses.size())
	node.add_to_group("distance_culled",true)
	node.add_to_group("overview_detail",true)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		var pose:Transform3D = poses[i]
		pose.origin -= node.position
		mm.set_instance_transform(i,pose)
	node.multimesh = mm
	meadow.add_child(node)
	node.owner = meadow

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("A graphics driver is required to save MultiMesh transforms.")
		quit(1)
		return
	rng.seed = 111203
	patches.seed = 232
	patches.frequency = 0.16
	patches.fractal_octaves = 2
	prepare_mask()
	var shrub:Mesh = load(OUT+"bush_small.res")
	var grass := plant(false)
	var flowers := plant(true)
	meadow.name = "Groundcover"
	for x in 15:
		for z in 20:
			var blades := []
			var blooms := []
			var shrubs := []
			for i in 16:
				for j in 16:
					var p := Vector2(x,z)*CELL+Vector2(i+rng.randf(),j+rng.randf())*CELL/16.0
					if p.x<3.8 or p.y<maxf(10,4+p.x*0.29) or p.y>231 or p.x>minf(174,94+p.y*0.75): continue
					if mask.get_pixelv(Vector2i(p/STEP)).r>0: continue
					var density := smoothstep(-0.54,0.5,patches.get_noise_2dv(p))
					if rng.randf()>0.68+0.38*density: continue
					var garden := p.distance_to(Vector2(56,220))<7 or p.distance_to(Vector2(64,223))<4
					var flowering := rng.randf()<(0.23 if garden else 0.075)*density
					var width := rng.randf_range(0.84,1.43)
					var height := rng.randf_range(0.7,1.26)*(0.65+density*0.72)
					var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,height,width))
					var pose := Transform3D(basis,Vector3(p.x,-0.009,p.y))
					# Occasional low thickets in clearings, set back from paths and pickups.
					if density>0.62 and i%2==0 and j%2==0 and not garden and patches.get_noise_2dv(p*0.48)>0.42:
						var clear := true
						for corner in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
							if mask.get_pixelv(Vector2i((p+corner)/STEP)).r>0: clear = false
						if clear:
							var bush := pose
							bush.basis = basis.scaled(Vector3(0.94,0.62,0.94))
							shrubs.append(bush)
					if flowering: blooms.append(pose)
					else: blades.append(pose)
			# Small beds framing the entry, clear of the first bottle.
			for pos in [Vector2(54.65,221.3),Vector2(54.89,220.73),Vector2(55.48,220.52),Vector2(57.9,224.85),Vector2(59.3,224.72)]:
				if Vector2i(pos/CELL)==Vector2i(x,z):
					blooms.append(Transform3D(Basis(Vector3.UP,pos.x*3.0),Vector3(pos.x,0,pos.y)))
			batch(Vector2i(x,z),"thicket",shrub,shrubs)
			batch(Vector2i(x,z),"grass_clump",grass,blades)
			batch(Vector2i(x,z),"wildflowers",flowers,blooms)
	print(totals)
	var packed := PackedScene.new()
	var result := packed.pack(meadow)
	if result==OK: result = ResourceSaver.save(packed,SCENE)
	meadow.free()
	quit(result)
