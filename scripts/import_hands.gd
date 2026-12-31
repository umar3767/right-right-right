extends SceneTree
# Convert Blender's right-handed, clockwise indexed export to native resources.
func _initialize():
	# Legacy driver only. The navigator now comes from import_navigator.gd.
	for name in ["glove"]:
		for lod in 2:
			var key=name+str(lod)
			var file=FileAccess.open("res://../build/"+key+".bin",FileAccess.READ)
			var count=file.get_32()
			var tris=file.get_32()
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in count:
				var pos=Vector3(file.get_float(),file.get_float(),file.get_float())
				var normal=Vector3(file.get_float(),file.get_float(),file.get_float())
				st.set_color(Color8(file.get_8(),file.get_8(),file.get_8(),file.get_8()))
				st.set_normal(normal)
				st.set_uv(Vector2(pos.x+pos.z*0.7,pos.y+pos.z*0.4)*9)
				st.add_vertex(pos)
			for j in tris*3: st.add_index(file.get_16())
			if file.get_position()!=file.get_length() or ResourceSaver.save(st.commit(),"res://"+key+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
				quit(1)
				return
	quit()
