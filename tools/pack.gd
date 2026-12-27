extends SceneTree
func _init():
 var pack=PCKPacker.new()
 print(pack.pck_start(ProjectSettings.globalize_path("res://../dist/JustRace.pck")))
 pack.add_file("res://.godot/global_script_class_cache.cfg","res://../tools/cache.cfg")
 for file in DirAccess.get_files_at("res://"):
  var include=file.get_extension() in ["pcm","json","tscn","godot"] or file in ["main.gd","powertrain.gd","mobile_steering.gd","rear_car.gd","mobile_pad.gd","nd.png","g82.png","rs.png","r35.png","a90.png"] or file.get_extension()=="png" and (file.begins_with("show") or file.begins_with("steer") or file.begins_with("cluster") or file.begins_with("bootlogo") or file.begins_with("tracklogo"))
  if include: print(file," ",pack.add_file("res://"+file,"res://"+file))
 print(pack.flush())
 quit()



