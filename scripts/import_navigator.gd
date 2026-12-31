extends SceneTree
# Paired with navigator_hand.py. Use checked-in resources for normal builds.
func _initialize():
	for lod in 2:
		if not save_palm(lod):
			quit(1)
			return
	quit()

func save_palm(lod):
	var file=FileAccess.open("res://../build/palm%d.bin"%lod,FileAccess.READ)
	if not file: return false
	var count=file.get_32()
	var indices=file.get_32()
	if count>65535 or indices%3 or file.get_length()!=8+count*32+indices*2: return false
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var pos=Vector3(file.get_float(),file.get_float(),file.get_float())
		st.set_normal(Vector3(file.get_float(),file.get_float(),file.get_float()))
		st.set_uv(Vector2(file.get_float(),file.get_float()))
		st.add_vertex(pos)
	for j in indices: st.add_index(file.get_16())
	st.generate_tangents()
	var mesh=st.commit()
	mesh.resource_name="Rigged hand by Elena FF - GPS LOD%d - CC BY-SA 4.0"%lod
	mesh.set_meta("source_uid","eae97cc2a742413cb5338ab942b12c1e")
	return ResourceSaver.save(mesh,"res://palm%d.res"%lod,ResourceSaver.FLAG_COMPRESS)==OK
