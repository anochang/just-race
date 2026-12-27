extends RefCounted

# Each signed half-axis is bindable independently.
const DEFAULTS=["a0-","a0+","a5+","a4+","b10","b9","b2","b6"]
const LABELS=["左转","右转","油门","刹车","升挡","降挡","回正","暂停 / 继续"]
const BUTTONS=["A","B","X","Y","Back","Guide","Start","LS","RS","LB","RB","D-pad ↑","D-pad ↓","D-pad ←","D-pad →"]
const AXES=["LX","LY","RX","RY","LT","RT"]
const ENTRY=Rect2(682,125,222,53)
const RESET=Rect2(268,551,210,56)
const DONE=Rect2(802,551,210,56)
var bindings=DEFAULTS.duplicate()
var opened=false
var waiting=-1
var device=-1
var held={}
var status=""

func setup(cfg):
 var saved=cfg.get_value("gamepad","bindings",[])
 if saved is Array and saved.size()==DEFAULTS.size():
  bindings=saved
 var pads=Input.get_connected_joypads()
 if pads.size(): device=pads[0]

func save(cfg):
 cfg.set_value("gamepad","bindings",bindings)
 if cfg.save("user://results.cfg")!=OK: status="保存失败"

func name_for(code):
 var n=int(code.substr(1))
 if code.begins_with("b"):
  return BUTTONS[n] if n<BUTTONS.size() else "Button "+str(n)
 n=int(code.substr(1,code.length()-2))
 return (AXES[n] if n<AXES.size() else "Axis "+str(n))+code.right(1)

func value(code):
 if device<0: return 0.
 if code.begins_with("b"):
  return float(Input.is_joy_button_pressed(device,int(code.substr(1))))
 var axis=int(code.substr(1,code.length()-2))
 return Input.get_joy_axis(device,axis)*(-1. if code.ends_with("-") else 1.)

func strength(i):
 var dead=.12 if i<2 else .04
 return clampf((value(bindings[i])-dead)/(1.-dead),0.,1.)

func steer():
 var x=strength(1)-strength(0)
 return signf(x)*pow(absf(x),1.45)

func bind(code,cfg):
 var other=bindings.find(code)
 status="已保存"
 if other>=0 and other!=waiting:
  bindings[other]=bindings[waiting]
  status="已与"+LABELS[other]+"交换按键"
 bindings[waiting]=code
 waiting=-1
 save(cfg)

func handle(g,e):
 var code
 if e is InputEventJoypadMotion:
  var prefix="a"+str(e.axis)
  if e.axis_value<.35: held.erase(prefix+"+")
  if e.axis_value>-.35: held.erase(prefix+"-")
  if absf(e.axis_value)<.65: return
  code=prefix+("+" if e.axis_value>0 else "-")
 else:
  code="b"+str(e.button_index)
  if not e.pressed:
   held.erase(code)
   return
 if device!=e.device:
  device=e.device
  held.clear()
 if held.has(code): return
 held[code]=true
 if opened:
  if waiting>=0: bind(code,g.cfg)
  elif code=="b1": opened=false
  return
 if g.mode=="menu":
  if g.history_open or g.settings_open:
   if code=="b1":
    g.history_open=false
    g.settings_open=false
   elif g.settings_open and code=="b0": opened=true
   return
  match code:
   "b0","b6": g.begin()
   "b3": g.settings_open=true
   "b11","b12":
    var order=[1,0,2,3,4,5]
    g.selected=order[posmod(order.find(g.selected)+(1 if code=="b12" else -1),6)]
   "b13","b14": g.change(1 if code=="b14" else -1)
  return
 var action=bindings.find(code)
 if g.mode=="drive":
  match action:
   4: g.request_shift(1)
   5: g.request_shift(-1)
   6:
    if g.start_countdown<=0.: g.recover()
   7:
    g.pedal_touches.clear()
    g.mode="pause"
 elif g.mode=="pause":
  if action==7 or code=="b0": g.mode="drive"
  elif code=="b1": g.mode="menu"
 elif code in ["b0","b6","b1"]: g.mode="menu"

func row(i):
 return Rect2(268+(i%2)*382,188+int(i/2.)*78,362,64)

func click(at,cfg):
 status=""
 if DONE.has_point(at):
  opened=false
  waiting=-1
 elif RESET.has_point(at):
  bindings=DEFAULTS.duplicate()
  waiting=-1
  status="已恢复默认"
  save(cfg)
 else:
  for i in LABELS.size():
   if row(i).has_point(at):
    waiting=-1 if waiting==i else i
    return

func draw(g):
 g.rect(0,0,1280,720,Color("070a10dc"))
 g.rect(230,70,820,580,Color("191e26"))
 g.rect(230,70,820,3,g.LIME)
 g.txt(268,128,"手柄设置   /   GameSir G8+",30)
 g.txt(856,126,"手柄已连接" if device>=0 else "手柄未连接",20,g.LIME if device>=0 else g.SOFT)
 g.txt(268,164,"轻触操作后，按下手柄按键或推动摇杆、扳机。重复按键会自动交换。",17,g.SOFT)
 for i in LABELS.size():
  var r=row(i)
  var x=r.position.x
  var y=r.position.y
  g.rect(x,y,362,64,Color("39434e") if waiting==i else Color("292f39"))
  g.txt(x+18,y+40,LABELS[i],21)
  g.txt(x+180,y+40,"等待输入..." if waiting==i else name_for(bindings[i]),21,g.LIME)
  g.rect(x,y+60,362*strength(i),4,g.LIME)
 g.txt(268,523,"再次轻触取消" if waiting>=0 else status if status!="" else "推动摇杆或按键可测试当前输入",18,g.SOFT)
 g.menu_button(RESET,"恢复默认")
 g.menu_button(DONE,"完成",true)

