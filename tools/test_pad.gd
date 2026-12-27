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

func run():
 var g=load("res://main.tscn").instantiate()
 g.mobile_mode=true
 root.add_child(g)
 await process_frame
 var pad=g.mobile_pad
 g.mode="menu"
 press(g,JOY_BUTTON_Y)
 press(g,JOY_BUTTON_A)
 assert(pad.opened)
 await process_frame
 for code in pad.bindings: print(pad.name_for(code))
 pad.click(pad.row(2).get_center(),g.cfg)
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
 pad.click(pad.DONE.get_center(),g.cfg)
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
 print("Gamepad tests passed")
 quit()
