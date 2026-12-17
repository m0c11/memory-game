extends SceneTree
## Static lighting mask for the lawn. One texel per 25 cm across the whole site.
## Red is sky exposure, green is the spill from lit windows. No runtime projectors.
const SIDE := 1024
const STEP := 0.25
var mask := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RG8)

func stamp(center: Vector2, axis: Vector2, extent: Vector2, falloff: float, shade: float, light: float) -> void:
	var radius := ceili((extent.length()+falloff)/STEP)
	var mid := Vector2i((center+Vector2(24,0))/STEP)
	for y in range(maxi(0,mid.y-radius),mini(SIDE,mid.y+radius+1)):
		for x in range(maxi(0,mid.x-radius),mini(SIDE,mid.x+radius+1)):
			var offset := (Vector2(x,y)+Vector2(0.5,0.5))*STEP-Vector2(24,0)-center
			var local := Vector2(offset.dot(axis),offset.cross(axis))
			var distance := (local.abs()-extent).max(Vector2.ZERO).length()
			if distance >= falloff: continue
			var k := 1.0-smoothstep(0.0,falloff,distance)
			var sample := mask.get_pixel(x,y)
			sample.r = minf(sample.r,1.0-k*shade)
			sample.g = maxf(sample.g,k*light)
			mask.set_pixel(x,y,sample)

func xz(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func _initialize() -> void:
	var site: Node3D = load("res://scenes/levels/venevitino.tscn").instantiate()
	mask.fill(Color(1,0,0))
	for wing in ["WestCabins","EastCabins","PublicSpaces"]:
		for house in site.get_node(wing).get_children():
			var service: bool = wing == "PublicSpaces"
			if service and not str(house.name).begins_with("Building"): continue
			var extent := Vector2(3.55,2.1) if service else Vector2(2.5,3.5)
			var center := xz(house.position)
			var axis := xz(house.basis.x).normalized()
			stamp(center,axis,extent*xz(house.scale),1.2,0.75,0)
			for side in [-1,1]:
				for pos in [Vector3(extent.x*side,0,0),Vector3(extent.x*0.55*side,0,extent.y),Vector3(extent.x*0.55*side,0,-extent.y)]:
					stamp(xz(house.transform*pos),axis,Vector2(0.16,0.16),3.15,0,1.0)
	for lantern in ["WestLantern","EastLantern"]:
		stamp(xz(site.get_node("Lighting/"+lantern).position),Vector2.RIGHT,Vector2.ZERO,3.8,0,1.0)
	for trunk in site.get_node("Vegetation").get_children():
		if str(trunk.name).begins_with("Tree"):
			stamp(xz(trunk.position),Vector2.RIGHT,Vector2.ZERO,2.7,0.8,0)
	for cell in site.get_node("LushVegetation/Trees").get_children():
		for trunk in cell.get_node("Trunks").get_children():
			stamp(xz(cell.transform*trunk.position),Vector2.RIGHT,Vector2.ZERO,2.8,0.8,0)
	mask.generate_mipmaps()
	var tex := ImageTexture.create_from_image(mask)
	var result := ResourceSaver.save(tex,"res://assets/optimized/grove/meadow_light.res",ResourceSaver.FLAG_COMPRESS)
	site.free()
	quit(result)
