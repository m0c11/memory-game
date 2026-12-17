extends RefCounted
## Offline authoring only. Imported GLBs duplicate visually identical materials.
## Compare stored render properties and texture payloads, never names or object IDs.
var cache: Dictionary = {}
func key(resource: Resource) -> String:
	if resource == null: return "null"
	var id := resource.get_instance_id()
	if cache.has(id): return cache[id]
	var value := resource.get_class() + ":"
	if resource is Texture2D:
		var image: Image = resource.get_image()
		assert(image != null, "A texture must have readable pixels before deduplication")
		value += str([image.get_width(), image.get_height(), image.get_format(), image.has_mipmaps()])
		value += digest(image.get_data())
	else:
		for property in resource.get_property_list():
			var name: String = property.name
			if not (property.usage & PROPERTY_USAGE_STORAGE): continue
			if name in ["resource_path", "resource_name", "resource_local_to_scene", "script"]: continue
			var stored = resource.get(name)
			value += name + "=" + (key(stored) if stored is Resource else var_to_str(stored)) + ";"
	var result := digest(value.to_utf8_buffer())
	cache[id] = result
	return result
func digest(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode()
