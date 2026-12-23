extends Node3D

# Lightweight exterior geometry uses model-specific dimensions and the existing
# rear artwork for the fascia, lights, badges and exhaust.
const DIMENSIONS=[Vector3(1.735,1.235,3.915),Vector3(1.887,1.393,4.794),Vector3(1.90,1.322,4.572),Vector3(1.895,1.370,4.710),Vector3(1.854,1.292,4.379)]
const COLORS=["aa1425","1247a6","efbd17","d2d5d8","b51629"]
const CROPS=[Rect2(.018,.25,.964,.65),Rect2(.026,.252,.948,.63),Rect2(.028,.33,.944,.57),Rect2(.022,.265,.956,.63),Rect2(.020,.276,.96,.62)]
var wheels=[]
var brake_lamps=[]

func paint_material(color):
 var material=ShaderMaterial.new()
 material.shader=Shader.new()
 material.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 body_color : source_color;
varying vec3 local_normal;
void vertex(){local_normal=NORMAL;}
void fragment(){
 vec3 n=normalize(local_normal);
 float lit=.76+.24*abs(dot(n,normalize(vec3(-.55,.85,.4))));
 float edge=pow(abs(dot(n,normalize(vec3(.18,.95,.2)))),10.);
 ALBEDO=body_color.rgb*lit+vec3(.10,.105,.12)*edge;
}"""
 material.set_shader_parameter("body_color",Color(color))
 return material

func flat_material(color):
 var material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.albedo_color=Color(color)
 return material

func body_ring(z,w,base,top):
 var lower=lerpf(base,top,.22)
 var middle=lerpf(base,top,.57)
 return [Vector3(-w*.76,base,z),Vector3(-w*.94,lower,z),Vector3(-w,middle,z),Vector3(-w*.94,top-.09,z),Vector3(-w*.76,top-.025,z),Vector3(-w*.40,top,z),Vector3(w*.40,top,z),Vector3(w*.76,top-.025,z),Vector3(w*.94,top-.09,z),Vector3(w,middle,z),Vector3(w*.94,lower,z),Vector3(w*.76,base,z)]

func loft(rows,material):
 var rings=[]
 for row in rows: rings.append(body_ring(row[0],row[1],row[2],row[3]))
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(rings.size()-1):
  for k in rings[j].size():
   var n=(k+1)%rings[j].size()
   for v in [rings[j][k],rings[j+1][k],rings[j+1][n],rings[j][k],rings[j+1][n],rings[j][n]]:
    st.add_vertex(v)
 for end in [0,rings.size()-1]:
  for k in range(1,rings[end].size()-1):
   for v in [rings[end][0],rings[end][k],rings[end][k+1]]: st.add_vertex(v)
 st.generate_normals()
 var instance=MeshInstance3D.new()
 instance.mesh=st.commit()
 instance.material_override=material
 add_child(instance)
 return instance

func block(size,pos,material):
 var node=MeshInstance3D.new()
 node.mesh=BoxMesh.new()
 node.mesh.size=size
 node.position=pos
 node.material_override=material
 add_child(node)
 return node

func build(car,rear_image):
 var d=DIMENSIONS[car]
 var x=d.x*.5
 var z=d.z*.5
 var top=d.y
 var deck=[.83,.94,.94,.92,.88][car]
 var paint=paint_material(COLORS[car])
 var dark=paint_material("191d23")
 var glass=paint_material("26353d")
 var tire=flat_material("15161a")
 var alloy=paint_material("737982")
 loft([[-z,x*.78,.22,.67],[-z*.81,x*.96,.20,.76],[-z*.46,x,.21,.83],[z*.35,x,.20,deck],[z*.79,x*.98,.19,deck],[z,x*.93,.23,deck-.025]],paint)
 # Sloping rear screen, roof and painted C-pillars.
 var back=[.59,.65,.71,.68,.64][car]
 loft([[-z*.39,x*.69,.78,top*.77],[-z*.20,x*.68,.80,top], [z*.27,x*.65,.81,top-.025],[z*back,x*.78,.80,deck+.045]],glass)
 loft([[-z*.20,x*.64,top-.055,top+.012],[z*.26,x*.61,top-.07,top-.015]],dark if car in [0,1,2] else paint)
 for side in [-1,1]:
  for axle in [-1,1]:
   var rim=MeshInstance3D.new()
   var cylinder=CylinderMesh.new()
   cylinder.top_radius=.326 if car==0 else .35
   cylinder.bottom_radius=cylinder.top_radius
   cylinder.height=.24
   cylinder.radial_segments=20
   rim.mesh=cylinder
   rim.rotation.z=PI/2.
   rim.position=Vector3(side*x*.91,cylinder.top_radius,axle*z*.65)
   rim.material_override=tire
   add_child(rim)
   wheels.append(rim)
   var hub=MeshInstance3D.new()
   var disk=CylinderMesh.new()
   disk.top_radius=cylinder.top_radius*.68
   disk.bottom_radius=disk.top_radius
   disk.height=.025
   disk.radial_segments=16
   hub.mesh=disk
   hub.position=Vector3(0,-side*.12,0)
   hub.material_override=alloy
   rim.add_child(hub)
 var window_region=[Rect2(.24,.055,.52,.205),Rect2(.23,.05,.54,.21),Rect2(.24,.10,.52,.195),Rect2(.23,.05,.54,.19),Rect2(.25,.025,.50,.24)][car]
 var artwork_size=Vector2(rear_image.get_size())
 var rear_window_material=flat_material(Color.WHITE)
 rear_window_material.albedo_texture=ImageTexture.create_from_image(rear_image.get_region(Rect2i(Vector2i(window_region.position*artwork_size),Vector2i(window_region.size*artwork_size))))
 var window_points=[Vector3(-x*.53,top+.002,z*.27),Vector3(x*.53,top+.002,z*.27),Vector3(x*.68,deck+.085,z*back),Vector3(-x*.68,deck+.085,z*back)]
 var uv=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
 var window_surface=SurfaceTool.new()
 window_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in [0,1,2,0,2,3]:
  window_surface.set_uv(uv[i])
  window_surface.add_vertex(window_points[i])
 window_surface.generate_normals()
 var rear_window=MeshInstance3D.new()
 rear_window.mesh=window_surface.commit()
 rear_window.material_override=rear_window_material
 add_child(rear_window)
 var crop=CROPS[car]
 var size=Vector2(rear_image.get_size())
 var area=Rect2i(Vector2i(crop.position*size),Vector2i(crop.size*size))
 var panel=MeshInstance3D.new()
 var surface=QuadMesh.new()
 surface.size=Vector2(d.x*.925,deck-.22)
 panel.mesh=surface
 panel.position=Vector3(0,(deck+.22)*.5,z+.012)
 var face=flat_material(Color.WHITE)
 face.albedo_texture=ImageTexture.create_from_image(rear_image.get_region(area))
 face.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
 panel.material_override=face
 add_child(panel)
 # Distinct rear aero profiles.
 if car==2:
  for side in [-1,1]:
   var support=block(Vector3(.045,.36,.14),Vector3(side*x*.61,deck+.18,z*.79),dark)
   support.rotation.x=.15
  block(Vector3(d.x*1.03,.055,.34),Vector3(0,deck+.37,z*.79),dark)
  for side in [-1,1]: block(Vector3(.045,.18,.38),Vector3(side*x,deck+.37,z*.79),dark)
 elif car==3:
  for side in [-1,1]: block(Vector3(.11,.16,.17),Vector3(side*x*.60,deck+.10,z*.79),paint)
  block(Vector3(d.x*.87,.055,.20),Vector3(0,deck+.22,z*.79),paint)
 elif car==1 or car==4:
  block(Vector3(d.x*.76,.045,.10),Vector3(0,deck+.015,z*.87),dark if car==1 else paint)
 for side in [-1,1]:
  var width=[.20,.38,.68,.19,.32][car]
  var light=block(Vector3(width,.045,.015),Vector3(side*x*.64,deck-.13,z+.026),flat_material("ff3f2b"))
  light.visible=false
  brake_lamps.append(light)
 var shadow=MeshInstance3D.new()
 shadow.mesh=PlaneMesh.new()
 shadow.mesh.size=Vector2(d.x*1.45,d.z*1.35)
 shadow.position.y=.035
 var shade=ShaderMaterial.new()
 shade.shader=Shader.new()
 shade.shader.code="""shader_type spatial; render_mode unshaded,cull_disabled;
void fragment(){float r=length((UV-vec2(.5))*2.); ALBEDO=vec3(.01); ALPHA=.48*(1.-smoothstep(.45,1.,r));}"""
 shadow.material_override=shade
 add_child(shadow)

func animate(speed,brake,dt):
 for wheel in wheels: wheel.rotate_object_local(Vector3.UP,-speed*dt/.34)
 for lamp in brake_lamps: lamp.visible=brake>.12
