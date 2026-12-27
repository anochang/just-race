extends SceneTree
func _init(): run.call_deferred()
func tap(g,at):
 for state in [true,false]:
  var e=InputEventScreenTouch.new()
  e.position=g.mobile_offset+at
  e.index=0
  e.pressed=state
  g._input(e)
func run():
 var g=load("res://main.tscn").instantiate()
 g.mobile_mode=true
 root.add_child(g)
 await process_frame
 assert(g.preview_index==0 and g.view==1 and not g.MOBILE_BUTTONS.has("view"))
 for i in 5:
  tap(g,Vector2(112,121+i*45))
  assert(g.car==i)
  for j in 3:
   tap(g,g.angle_button(j).get_center())
   assert(g.preview_index==j)
   var tex=g.kart_texture(i,g.ANGLES[j])
   assert(tex.get_width()==1024)
  tap(g,g.START_BUTTON.get_center())
  assert(g.mode=="drive" and g.kart_index==i and g.kart.is_visible_in_tree())
  assert(g.kart.texture.get_width()==1024 and g.view==1)
  g.start_countdown=0.
  g.recover()
  g.camera_update()
  assert(g.kart_index==i and g.view==1)
  tap(g,g.mobile_bounds("pause").get_center())
  assert(g.mode=="pause")
  tap(g,Vector2(802,568))
  assert(g.mode=="menu")
  g.enter_showroom()
  assert(g.preview_index==0)
  print("Verified three angles and chase for ",g.CARS[i])
 g.pad_connection(0,true)
 for button in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
  var event=InputEventJoypadButton.new()
  event.pressed=true
  event.button_index=button
  g._input(event)
  assert(g.preview_index==(2 if button==JOY_BUTTON_LEFT_SHOULDER else 0))
 print("Pokemon edition passed")
 quit()
