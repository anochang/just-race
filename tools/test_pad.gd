extends SceneTree
# Run with an isolated APPDATA directory to avoid modifying player settings.
func _init():
 run.call_deferred()

func press(g,index):
 var e=InputEventJoypadButton.new()
 e.button_index=index
 e.pressed=true
 g._input(e)
 e.pressed=false
 g._input(e)

func axis(index,amount):
 var e=InputEventJoypadMotion.new()
 e.axis=index
 e.axis_value=amount
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func touch(g,control,index):
 var e=InputEventScreenTouch.new()
 e.position=g.mobile_bounds(control).get_center()+g.mobile_offset
 e.index=index
 e.pressed=true
 g._input(e)

func run():
 var g=load("res://main.tscn").instantiate()
 g.mobile_mode=true
 root.add_child(g)
 await process_frame
 var pad=g.mobile_pad
 g.mode="menu"
 g.pad_connection(0,true)
 assert(g.pad_active())
 press(g,JOY_BUTTON_Y)
 press(g,JOY_BUTTON_A)
 assert(pad.opened)
 await process_frame
 for code in pad.bindings: print(pad.name_for(code))
 press(g,JOY_BUTTON_DPAD_DOWN)
 press(g,JOY_BUTTON_A)
 assert(pad.waiting==2)
 press(g,JOY_BUTTON_A)
 assert(pad.bindings[2]=="b0" and g.mode=="menu")
 pad.click(pad.row(5).get_center(),g.cfg)
 press(g,JOY_BUTTON_RIGHT_SHOULDER)
 assert(pad.bindings[4]=="b9" and pad.bindings[5]=="b10")
 pad.click(pad.row(0).get_center(),g.cfg)
 axis(2,-.9)
 assert(pad.bindings[0]=="a2-" and pad.steer()<-.7)
 var saved=ConfigFile.new()
 assert(saved.load("user://results.cfg")==OK)
 assert(saved.get_value("gamepad","bindings")==pad.bindings)
 pad.click(pad.RESET.get_center(),g.cfg)
 assert(pad.bindings==pad.DEFAULTS)
 press(g,JOY_BUTTON_B)
 press(g,JOY_BUTTON_B)
 press(g,JOY_BUTTON_A)
 assert(g.mode=="drive")
 axis(0,.08)
 assert(pad.steer()==0.)
 axis(0,1.)
 axis(5,.5)
 assert(pad.steer()==1. and pad.strength(2)>.45 and pad.strength(2)<.51)
 g.manual_transmission=true
 g.ready_time=1
 g.start_countdown=0.
 press(g,JOY_BUTTON_RIGHT_SHOULDER)
 assert(g.pending_shift==1)
 press(g,JOY_BUTTON_START)
 assert(g.mode=="pause")
 press(g,JOY_BUTTON_START)
 assert(g.mode=="drive")
 g.pad_connection(0,false)
 assert(g.mode=="pause" and pad.device==-1)
 g.manual_transmission=false
 g.mode="drive"
 touch(g,"brake",3)
 assert(g.mobile_pedal("brake")==1.)
 g.pad_connection(0,true)
 assert(g.pedal_touches.is_empty())
 touch(g,"brake",5)
 touch(g,"pause",6)
 assert(g.pedal_touches.is_empty() and g.mode=="drive")
 axis(0,0.)
 axis(5,0.)
 g.offset=12.
 g.gear=4
 g.speed=30.
 g.brake=1.
 press(g,JOY_BUTTON_X)
 assert(g.invalid and g.gear==1 and g.speed==0 and g.brake==0)
 axis(5,1.)
 for i in 60: g._process(1./60.)
 assert(g.speed>1. and g.gear==1)
 axis(4,1.)
 press(g,JOY_BUTTON_X)
 for i in 40: g._process(1./60.)
 assert(g.brake_warning>.4 and g.speed<.5)
 axis(4,0.)
 for i in 60: g._process(1./60.)
 assert(g.speed>1. and g.brake_warning==0.)
 g.pad_connection(0,false)
 assert(not g.pad_active() and g.mode=="pause")
 g.mode="drive"
 touch(g,"brake",3)
 touch(g,"recover",4)
 assert(g.pedal_touches.is_empty() and g.speed==0)
 touch(g,"gas",5)
 for i in 60: g._process(1./60.)
 assert(g.speed>1.)
 print("Gamepad, hotplug, brake warning and AT recovery tests passed")
 quit()
