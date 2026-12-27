extends RefCounted

# Each signed half-axis is bindable independently.
const DEFAULTS=["a0-","a0+","a5+","a4+","b10","b9","b2","b6","b3"]
const LABELS=["左转","右转","油门","刹车","升挡","降挡","回正","暂停 / 继续","切换视角"]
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
var result_focus=0
var focus=0
var assist_row=0
var deadline=0
var trigger_zero=Vector2.ZERO

func profile_key():
 return "zero_"+(Input.get_joy_name(device)+"|"+Input.get_joy_guid(device)).sha256_text()

func load_triggers(cfg):
 trigger_zero=Vector2.ZERO
 if device<0: return
 var saved=cfg.get_value("gamepad",profile_key(),Vector2.ZERO)
 if saved is Vector2 and saved.x in [0.,.5] and saved.y in [0.,.5]:
  trigger_zero=saved

func calibrate(cfg):
 if device<0: return
 var zero=Vector2.ZERO
 for i in 2:
  var raw=Input.get_joy_axis(device,JOY_AXIS_TRIGGER_LEFT+i)
  if absf(raw-.5)<=.025:
   zero[i]=.5
  elif absf(raw)>.04:
   status="请完全松开 LT 和 RT 后重试"
   return
 trigger_zero=zero
 status="已校准  LT %d%%   RT %d%%" % [roundi(zero.x*100),roundi(zero.y*100)]
 save(cfg)

func axis_value(axis,raw):
 if axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
  var zero=trigger_zero[axis-JOY_AXIS_TRIGGER_LEFT]
  if zero>0.: return clampf((raw-zero)/(1.-zero),0.,1.)
 return raw

func setup(cfg):
 var saved=cfg.get_value("gamepad","bindings",[])
 # Keep all eight custom bindings from 1.1.6.1.
 if saved is Array and saved.size()==8:
  saved=saved.duplicate()
  for code in ["b3","b8","b7","b0","b1","b9","b10","b11","b12"]:
   if not saved.has(code):
    saved.append(code)
    break
 if saved is Array and saved.size()==DEFAULTS.size():
  bindings=saved
 var pads=Input.get_connected_joypads()
 if pads.size(): device=pads[0]
 load_triggers(cfg)

func save(cfg):
 if device>=0: cfg.set_value("gamepad",profile_key(),trigger_zero)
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
 return axis_value(axis,Input.get_joy_axis(device,axis))*(-1. if code.ends_with("-") else 1.)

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
 if device!=e.device:
  # Android may enumerate another input device before the actual controller.
  if g.mode!="menu" or not (e is InputEventJoypadButton and e.pressed): return
  if not Input.get_connected_joypads().has(e.device): return
  device=e.device
  held.clear()
  load_triggers(g.cfg)
 var code
 if e is InputEventJoypadMotion:
  var amount=axis_value(e.axis,e.axis_value)
  var prefix="a"+str(e.axis)
  if amount<.35: held.erase(prefix+"+")
  if amount>-.35: held.erase(prefix+"-")
  if absf(amount)<.65: return
  code=prefix+("+" if amount>0 else "-")
 else:
  code="b"+str(e.button_index)
  if not e.pressed:
   held.erase(code)
   return
 if held.has(code): return
 held[code]=true
 # Keep raw stick directions for driving and remapping.
 if g.mode!="drive" and waiting<0:
  code={"a0-":"b13","a0+":"b14","a1-":"b11","a1+":"b12"}.get(code,code)
 if opened:
  if waiting>=0:
   bind(code,g.cfg)
   return
  status=""
  match code:
   "b1": opened=false
   "b0":
    waiting=focus
    deadline=Time.get_ticks_msec()+8000
   "b2": calibrate(g.cfg)
   "b3": click(RESET.get_center(),g.cfg)
   "b11": focus=maxi(0,focus-2)
   "b12": focus=mini(LABELS.size()-1,focus+2)
   "b13": focus=posmod(focus-1,LABELS.size())
   "b14": focus=(focus+1)%LABELS.size()
  return
 if g.mode=="menu":
  if g.history_open:
   if code=="b1": g.history_open=false
   elif code in ["b0","b13","b14"]: g.history_lap_view=!g.history_lap_view
   return
  if g.settings_open:
   match code:
    "b1": g.settings_open=false
    "b0": opened=true
    "b11","b12": assist_row=posmod(assist_row+(1 if code=="b12" else -1),4)
    "b13","b14": g.assist[assist_row]=clampi(g.assist[assist_row]+(5 if code=="b14" else -5),0,100)
   return
  match code:
   "b9": g.show_angle+=PI/4
   "b10": g.show_angle-=PI/4
   "b6": g.begin()
   "b0":
    if g.selected==7: g.history_open=true
    elif g.selected==8: g.settings_open=true
    else: g.begin()
   "b3": g.settings_open=true
   "b2": g.history_open=true
   "b11","b12":
    var order=[1,0,2,3,4,5,6,7,8]
    g.selected=order[posmod(order.find(g.selected)+(1 if code=="b12" else -1),order.size())]
   "b13","b14":
    if g.selected>=7: g.selected=15-g.selected
    elif g.selected<6: g.change(1 if code=="b14" else -1)
  return
 var action=bindings.find(code)
 if g.mode=="drive":
  match action:
   4: g.request_shift(1)
   5: g.request_shift(-1)
   6:
    if g.start_countdown<=0.: g.recover()
   8: g.toggle_view()
   7:
    g.pedal_touches.clear()
    g.mode="pause"
 elif g.mode in ["pause","finish"]:
  if code in ["b11","b12","b13","b14"]:
   result_focus=posmod(result_focus+(1 if code in ["b12","b14"] else -1),3)
   return
  if code=="b0":
   if result_focus==1: g.begin()
   elif result_focus==2 or g.mode=="finish": g.mode="menu"
   else: g.mode="drive"
  elif code=="b1": g.mode="menu"
  elif code=="b3": g.begin()
  elif action==7 or code=="b6": g.mode="drive" if g.mode=="pause" else "menu"
  result_focus=0
 elif code in ["b0","b6","b1"]: g.mode="menu"

func row(i):
 return Rect2(268+(i%2)*382,181+int(i/2.)*65,362,57)

func click(at,cfg):
 status=""
 if DONE.has_point(at):
  opened=false
  waiting=-1
 elif RESET.has_point(at):
  trigger_zero=Vector2.ZERO
  bindings=DEFAULTS.duplicate()
  waiting=-1
  status="已恢复默认"
  save(cfg)
 else:
  for i in LABELS.size():
   if row(i).has_point(at):
    deadline=0
    waiting=-1 if waiting==i else i
    return

func draw(g):
 if waiting>=0 and deadline>0 and Time.get_ticks_msec()>deadline:
  waiting=-1
  status="已取消"
 g.rect(0,0,1280,720,Color("070a10dc"))
 g.rect(230,70,820,580,Color("191e26"))
 g.rect(230,70,820,3,g.LIME)
 g.txt(268,128,"手柄设置   /   GameSir G8+",30)
 g.txt(856,126,"手柄已连接" if device>=0 else "手柄未连接",20,g.LIME if device>=0 else g.SOFT)
 g.txt(268,164,"方向键选择    A 绑定    B 返回    Y 恢复默认    重复按键自动交换" if device>=0 else "请连接手柄后设置按键",17,g.SOFT)
 for i in LABELS.size():
  var r=row(i)
  var x=r.position.x
  var y=r.position.y
  g.rect(x,y,362,57,Color("435269") if waiting==i or (device>=0 and focus==i) else Color("292f39"))
  g.txt(x+18,y+36,LABELS[i],21)
  g.txt(x+180,y+36,"等待输入..." if waiting==i else name_for(bindings[i]),21,g.LIME)
  if i in [2,3] and waiting!=i:
   g.txt(x+290,y+36,"%d%%"%roundi(strength(i)*100),18,Color.WHITE)
  g.rect(x,y+53,362*strength(i),4,g.LIME)
 g.txt(268,523,"请按键或推动摇杆、扳机，8 秒后取消" if waiting>=0 else status if status!="" else "先按下再松开 LT 和 RT，双手松开扳机后按 X 校准",18,g.SOFT)
 g.menu_button(RESET,"Y  恢复默认" if device>=0 else "恢复默认")
 if device>=0: g.menu_button(Rect2(535,551,210,56),"X  校准扳机")
 g.menu_button(DONE,"B  返回" if device>=0 else "完成",true)

