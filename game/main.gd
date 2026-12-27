extends Node3D
const CARS=["Mazda MX-5","BMW M4","911 GT3 RS","Nissan GT-R","Toyota GR Supra"]
const TRACKS=["蒙扎   /   5.793 km","铃鹿   /   5.807 km","斯帕   /   7.004 km","银石   /   5.891 km","红牛环   /   4.318 km","英特拉格斯   /   4.309 km"]
const LEVEL=["简单 · 全辅助","中等 · 可调辅助","困难 · 无辅助"]
const DT=1.0/120
var track=0
var car=1
var family: int:
 get: return [0,1,2,1,1][car]
var level=1
var assist=[50,10,55,100]
var practice=0
var sa_front=0.0
var sa_rear=0.0
var load_f=0.0
var load_r=0.0
var lateral_g=0.0
var pitch=0.0
var cam_yaw=0.0
var travel=0.0
var view=0
var rear_model:Node3D
var rear_model_car=-1
var race_environment: Environment
var studio_active=false
var studio_car=-1
var show_angle=PI/4
var preview_cache={}
var menu_background:Texture2D
var menu_shadow:Texture2D
var show_drag=false
var settings_open=false
var menu_hover=Vector2.ZERO
var laps=3
var path=PackedVector2Array()
var heights=PackedFloat32Array()
var limits=PackedFloat32Array()
var corners=PackedFloat32Array()
var n=0
var idx=0
var advance=0
var pos=Vector2.ZERO
var yaw=0.0
var speed=0.0
var lateral=0.0
var spin=0.0
var steer=0.0
var gas=0.0
var brake=0.0
var brake_warning=0.
var offset=0.0
var timer=0.0
var total=0.0
var times=[]
var invalid=false
var mode="menu"
var cfg=ConfigFile.new()
var record=""
var prev=0.0
var oldtotal=0.0
var ghost=[]
var splits=[]
var delta_time=0.0
var cam=Camera3D.new()
var world=Node3D.new()
var body=Node3D.new()
var hud=Control.new()
var mobile_pad=preload("res://mobile_pad.gd").new()
var mobile_mode=OS.has_feature("android")
var macos_mode=OS.has_feature("macos")
var mobile_steering=preload("res://mobile_steering.gd").new()
var mobile_offset=Vector2.ZERO
var mobile_screen:TextureRect
var mobile_background:ColorRect
var pedal_touches={}
var menu_finger=-1
var calibration_flash=0.
var mobile_layout_open=false
var mobile_layout_positions={}
var mobile_layout_draft={}
var layout_drag_control=""
var layout_drag_finger=-1
var layout_drag_offset=Vector2.ZERO
var layout_save_failed=false
const MOBILE_BUTTONS={"brake":"刹车","gas":"油门","down":"− 降挡","up":"+ 升挡","pause":"暂停","calibrate":"校准","recover":"回正","view":"视角"}
const LAYOUT_SETTINGS_BUTTON=Rect2(374,531,290,47)
const LAYOUT_PAUSE_BUTTON=Rect2(744,603,176,40)
const MOBILE_SIZES=[Vector2i(768,432),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]

var font=SystemFont.new()
var selected=0
const KEY_DEFAULTS={"throttle":KEY_UP,"brake":KEY_A,"left":KEY_LEFT,"right":KEY_RIGHT,"downshift":KEY_Q,"upshift":KEY_E,"recover":KEY_R,"pause":KEY_P,"view":KEY_V}
const KEY_LABELS={"throttle":"油门","brake":"刹车","left":"左转","right":"右转","downshift":"降挡","upshift":"升挡","recover":"恢复车辆","pause":"暂停","view":"切换视角"}
var controls_keys=KEY_DEFAULTS.duplicate()
var keyboard_settings_open=false
var keyboard_draft={}
var key_binding_target=""
var keyboard_message=""
const HISTORY_TAB=Rect2(808,620,198,49)

var cue=0.0
var cue_dist=0
var skid=0.0
var sound=AudioStreamPlayer.new()
var motor=preload("res://powertrain.gd").new()
var shift_id=0
var shift_up=true
var muted=false
var wheelspin=0.
var slip_angle=0.
var throttle_lift=0.
var drifting=false
var drift_age=0.
var drift_peak=0.
var sound_msg=0.
var gear_time=0.
var rev_match=0.
var gear=1
var manual_transmission=false
var pending_shift=0
var shift_notice=0.
const GEAR_RATIOS=[0.,.295,.46,.65,.83,1.02,1.25,1.52]
const GTR_RATIOS=[0.,.29,.47,.68,.89,1.12,1.37]
const GEAR_SPEED=[57.,76.,83.,74.,73.]
const ENGINE_REDLINE=[7200.,7200.,9000.,7100.,7000.]
const UPSHIFT_TIME=[.115,.076,.060,.065,.080]
const DOWNSHIFT_TIME=[.105,.070,.058,.064,.078]
var rpm=900.0
var acc=0.0
var ready_time=0.0
var start_countdown=0.0
var go_flash=0.0
var final_lap_notice=0.0
var final_lap_shown=false
var start_lamps=[]
var last_light_stage=-1
var shift=0.0
var crt=ShaderMaterial.new()
var low=SubViewport.new()
func setup_video():
 if mobile_mode:
  get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
  Engine.max_fps=60
  mobile_background=ColorRect.new()
  mobile_background.color=Color("111821")
  mobile_background.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(mobile_background)
 low.size=MOBILE_SIZES[quality] if mobile_mode else SIZES[quality]
 low.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(low)
 var screen=TextureRect.new()
 screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 screen.size=Vector2(1280,720)
 screen.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 screen.texture=low.get_texture()
 screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
 crt.shader=Shader.new()
 crt.shader.code="""
shader_type canvas_item;
render_mode unshaded;
uniform float heading;
uniform float horizon;
uniform float ultra;
float hash(vec2 p){vec3 a=fract(p.xyx*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float noise(vec2 p){vec2 f=fract(p);f=f*f*(3.-2.*f);vec2 q=floor(p);return mix(mix(hash(q),hash(q+vec2(1,0)),f.x),mix(hash(q+vec2(0,1)),hash(q+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec3 c=texture(TEXTURE,UV).rgb;
 if(distance(c,vec3(.502,.714,.859))<.009){
 float x=UV.x+heading*0.57; float h=horizon/216.-UV.y;
 vec2 p=vec2(x*4.,h*11.);
 float cloud=noise(p)*0.55+noise(p*2.5)*0.28+noise(p*6.)*0.12+noise(p*18.)*0.05;
 c=mix(vec3(0.85,0.91,0.92),vec3(0.21,0.51,0.84),smoothstep(0.,0.48,h));
 c=mix(c,vec3(1.,0.99,0.95),smoothstep(.48,.72,cloud)*.82);
 float mountain=.025+noise(vec2(x*7.,0.))*.075+noise(vec2(x*19.,1.))*.035+noise(vec2(x*97.,1.))*.009;
 float ridge=.018+noise(vec2(x*10.+.41,9.))*.045+noise(vec2(x*34.,8.))*.019;
 float near_ridge=.005+noise(vec2(x*9.+2.,3.))*.034+noise(vec2(x*46.,1.))*.009;
 if(h<mountain){
  float slope=noise(vec2(x*39.,h*105.))*.6+noise(vec2(x*127.,h*215.))*.4;
  c=mix(vec3(.47,.59,.68),vec3(.62,.72,.78),slope*.55);
  c=mix(c,vec3(.78,.84,.85),smoothstep(.78,1.,h/max(.01,mountain))*.23);
 }
 if(h<ridge) c=mix(vec3(.28,.43,.48),vec3(.49,.62,.67),noise(vec2(x*21.,h*56.))*.68);
 if(h<near_ridge) c=mix(vec3(.24,.37,.37),vec3(.38,.50,.47),noise(vec2(x*44.,h*66.))*.72);
 }
 if(ultra>.5){
  vec2 a=UV-vec2(.5);
  c*=1.06-.23*dot(a,a);
  c=mix(c,c*vec3(1.07,1.014,.94),smoothstep(.38,.82,c.r));
  c+=.053*pow(max(0.,cos(heading-1.8)),6.)*(1.-smoothstep(0.,.74,UV.y))*vec3(1.,.77,.44);
 }
 COLOR=vec4(c,1.);
}
"""
 screen.material=crt
 add_child(screen)
 mobile_screen=screen
func _ready():
 DisplayServer.window_set_title("Just Race")
 setup_video()

 hud.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR


 cfg.load("user://results.cfg")
 if mobile_mode:
  mobile_pad.setup(cfg)
  if pad_active(): selected=1
  Input.joy_connection_changed.connect(pad_connection)

 load_keyboard_bindings()
 view=clampi(cfg.get_value("display","camera_view",0),0,1)
 quality=cfg.get_value("display","v06_quality",2 if mobile_mode else 3)
 manual_transmission=cfg.get_value("controls","manual_transmission",false)
 var saved_layout=cfg.get_value("controls","mobile_layout",{})
 if saved_layout is Dictionary:
  for control in MOBILE_BUTTONS:
   var position=saved_layout.get(control)
   if position is Vector2 and position.is_finite():
    mobile_layout_positions[control]=position.clamp(Vector2.ZERO,Vector2.ONE)
 low.add_child(world)
 low.add_child(guide)
 guide_mat=ShaderMaterial.new()
 guide_mat.shader=Shader.new()
 guide_mat.shader.code="shader_type spatial; render_mode unshaded,cull_disabled,fog_disabled; void fragment(){ ALBEDO=COLOR.rgb; }"
 guide.material_override=guide_mat
 low.add_child(body)
 low.add_child(cam)
 cam.far=850
 cam.near=0.08
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("80b6db")
 env.fog_enabled=true
 env.fog_density=0.0011
 env.fog_sky_affect=0.0
 env.fog_light_color=Color("c5daea")
 if mobile_mode:
  env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
  env.ambient_light_color=Color("c6d8ec")
  env.ambient_light_energy=.78
 cam.environment=env
 race_environment=env
 setup_showroom()
 add_child(hud)
 font.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
 font.font_names=["Microsoft YaHei UI","Microsoft YaHei","Arial"]
 setup_cabin()
 if mobile_mode or macos_mode:
  var bundled_font=ResourceLoader.load("res://mobile_ui.ttf")
  if bundled_font is Font:
   font=bundled_font
   num=bundled_font
   bold=bundled_font
   gauge_digits=bundled_font
   gauge_caption=bundled_font
 if mobile_mode:
  update_mobile_layout()
 hud.draw.connect(paint)
 var stream=AudioStreamGenerator.new()
 stream.mix_rate=32000
 stream.buffer_length=0.085
 sound.stream=stream
 add_child(sound)
 sound.play()
 load_track()
 reset()
 enter_showroom()
func p(i):
 return path[posmod(i,n)]
func direction(i,k=1):
 return (p(i+k)-p(i-k)).normalized()
func load_track():
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://"+["it-1922","jp-1962","be-1925","gb-1948","at-1969","br-1940"][track]+".json"))
 var pts=[]
 for a in data:
  pts.append(Vector2((a[0]-data[0][0])*cos(deg_to_rad(data[0][1])),data[0][1]-a[1])*111320)
 var dist=[0.0]
 for i in range(1,pts.size()):
  dist.append(dist[-1]+pts[i].distance_to(pts[i-1]))
 n=roundi([5793,5807,7004,5891,4318,4309][track]/2.0)
 path.clear()
 heights.clear()
 limits.resize(n)
 var j=1
 for i in n:
  var s=i*dist[-1]/n
  while dist[j]<s: j+=1
  path.append(pts[j-1].lerp(pts[j],inverse_lerp(dist[j-1],dist[j],s))*2*n/dist[-1])
 for a in 4:
  var copy=path.duplicate()
  for i in n: copy[i]=(p(i-2)+p(i)*2+p(i+2))/4
  path=copy
 var bridge=0
 if track==1:
  for i in range(0,n/2,3):
   for k in range(n/2,n-50,3):
    if k-i>80 and p(i).distance_squared_to(p(k))<14: bridge=k
 for i in n:
  var t=TAU*i/n
  var h=[2*sin(t),7*sin(t)+10*exp(-pow((i-bridge)/65.0,2)), -16*sin(t)+11*sin(t*2)-19*exp(-pow((i-425)/100.0,2)),3*sin(t)+2*sin(t*2),-18*sin(t)+6*sin(t*2),-10*sin(t)+8*sin(t*2)][track]
  heights.append(h)
  var curve=abs(direction(i-3,2).angle_to(direction(i+3,2)))/12
  limits[i]=clamp(sqrt([4.5,4.8,5.7,4.8,4.9][car]/max(curve,0.0001)),6,90)
 corners=limits.duplicate()
 for i in range(n*2-1,-1,-1):
  limits[i%n]=min(limits[i%n],sqrt(pow(limits[(i+1)%n],2)+4*[4.6,4.9,5.5,5.1,5.0][car]))
var history_open=false
var history_lap_view=false
func category():
 var namekey="snd7_%d_%d_%d_%d"%[track,(5 if car==3 else car),level,laps]
 if level==1:
  for value in assist: namekey+="_"+str(value)
 return namekey+"_manual" if manual_transmission else namekey
func lap_history_for(namekey):
 if cfg.has_section_key(namekey,"lap_history"):
  return cfg.get_value(namekey,"lap_history",[])
 var result=[]
 for race in cfg.get_value(namekey,"history",[]):
  for i in range(race.size()-1,1,-1):
   result.append([race[0],i-1,race[i]])
   if result.size()>=10: return result
 return result

func reset():
 brake_warning=0.
 pedal_touches.clear()
 menu_finger=-1
 if mobile_mode:
  mobile_steering.reset()
  calibration_flash=1.5
 clear_slip()
 drift_peak=0.
 gear_time=0.
 pending_shift=0
 shift_notice=0.
 motor.sync(shift_id)
 practice=0
 sa_front=0
 sa_rear=0
 load_f=0
 load_r=0
 lateral_g=0
 pitch=0
 idx=0
 advance=0
 pos=p(0)
 yaw=(p(180)-p(0)).angle() if track==0 else direction(0).angle()
 speed=0
 lateral=0
 spin=0
 steer=0
 gas=0
 brake=0
 offset=0
 gear=1
 shift=0
 rpm=900
 timer=0
 total=0
 times=[]
 invalid=false
 acc=0
 ready_time=0
 start_countdown=0.
 go_flash=0.
 final_lap_notice=0.
 final_lap_shown=false
 record=category()
 prev=cfg.get_value(record,"lap",0)/1000.0
 oldtotal=cfg.get_value(record,"total",0)/1000.0
 ghost=cfg.get_value(record,"splits",[])
 splits=[]
 delta_time=0
func aid(i):
 return [1.0,assist[i]*0.01,0.0][level]
func approach(x,target,rate):
 return move_toward(x,target,rate*DT)
func ratios():
 return GTR_RATIOS if car==3 else GEAR_RATIOS
func request_shift(direction_shift):
 if mode=="drive" and ready_time and start_countdown<=0. and manual_transmission:
  pending_shift=direction_shift
func transmission_step(ratio,frac,throttle):
 shift=maxf(0.,shift-DT)
 gear_time+=DT
 shift_notice=maxf(0.,shift_notice-DT)
 rev_match=maxf(0.,rev_match-DT*3900.)
 if shift>0. or gear_time<(.12 if manual_transmission else .18): return frac
 var next_gear=gear
 if manual_transmission:
  if pending_shift==0: return frac
  next_gear=clampi(gear+pending_shift,1,ratio.size()-1)
  pending_shift=0
  if next_gear<gear and frac*ratio[gear]/ratio[next_gear]>1.015:
   shift_notice=1.1
   return frac
 else:
  # Full-throttle shifts stay near the power peak. Part-throttle upshifts
  # and earlier brake/kickdown shifts keep the engine responsive.
  var up_at=lerpf(.83,[.966,.952,.974,.955,.956][car],smoothstep(.18,.88,throttle))
  var down_at=lerpf(.60,.74,smoothstep(.25,.9,throttle))
  down_at=maxf(down_at,lerpf(.60,.78,brake))
  if gear>1 and frac<down_at:
   var lower_frac=frac*ratio[gear]/ratio[gear-1]
   var allowed=lerpf(up_at-.035,.975,smoothstep(.12,.65,brake))
   if lower_frac<=allowed: next_gear=gear-1
  if next_gear==gear and gear<ratio.size()-1 and frac>=up_at and ((throttle>.12 and brake<.15) or frac>=.995):
   next_gear=gear+1
 if next_gear==gear: return frac
 shift_up=next_gear>gear
 gear=next_gear
 shift=UPSHIFT_TIME[car] if shift_up else DOWNSHIFT_TIME[car]
 shift_id+=1
 gear_time=0.
 if not shift_up: rev_match=[420.,590.,810.,645.,570.][car]
 return speed/(ratio[gear]*GEAR_SPEED[car])
func step(turn,throttle,stop):
 var f=Vector2.from_angle(yaw)
 var r=f.rotated(PI/2)
 var v=max(speed,2.5)
 var wb=[2.31,2.86,2.46,2.78,2.47][car]
 var mu=[1.06,1.13,1.39,1.19,1.17][car]
 var grip=9.81*mu+[0.00008,0.00018,0.00135,0.00034,0.00024][car]*speed*speed
 var grass=abs(offset)>7.4
 if grass: grip*=0.42
 var sensitivity=assist[0]*0.01 if level==1 else 0.5
 var gain=lerpf(0.72,1.28,sensitivity)
 var release=abs(turn)<0.01 or turn*steer<0
 var lock=clamp(atan(wb*grip/(v*v))*1.12+0.072,0.06,0.55)
 lock*=lerpf(0.71,1.0,smoothstep(12.,21.,speed)) if speed>=12 else lerpf(1.,0.71,smoothstep(4.,12.,speed))
 var opposing=turn*slip_angle>0.0 and abs(slip_angle)>3.
 var manual=turn*lock*gain
 var target=manual
 steer=approach(steer,clamp(target,-0.57,0.57),max(0.105,lock*(5.8 if opposing else (4.7 if release else 2.0*gain))*[1.04,1.0,1.05,.87,1.09][car]))
 var limit=limits[(idx+2)%n]
 if level!=2:
  cue=limit
  cue_dist=0
  for j in range(4,100,4):
   var next=limits[(idx+j)%n]
   if next<cue:
    cue=next
    cue_dist=j*2
 var automatic=0. if grass else clamp((speed-limit+1.2)*0.65,0,1)*aid(1)
 # Show a live brake conflict instead of silently overriding an actual brake.
 if pad_active() and speed<.5 and throttle>.25 and stop>.12:
  brake_warning+=DT
 else:
  brake_warning=0.
 var old_gas=gas
 gas=approach(gas,throttle*(1-max(stop,automatic)),5)
 brake=approach(brake,max(stop,automatic),10)
 throttle_lift=clamp(throttle_lift-DT*1.85+max(0.,old_gas-gas),0.,1.)
 var ratio=ratios()
 var red=ENGINE_REDLINE[car]
 var frac=speed/(ratio[gear]*GEAR_SPEED[car])
 frac=transmission_step(ratio,frac,throttle)
 var desired_rpm=clamp(max(900.+gas*950.,frac*red)+rev_match+wheelspin*gas*[640.,1250.,1020.,610.,1050.][car],900.,red*1.016)
 rpm=lerpf(rpm,desired_rpm,DT*(23. if shift>0. else 15.))
 var power=[111,192,233,216,170][car]
 var drive=min([5.6,9.2,11.5,10.7,8.5][car]*(0.84+0.16*sin(frac*PI)),power/v)*gas*(0.12 if shift>0 else 1.0)
 if manual_transmission:
  # The automated clutch lets the car pull away; a high gear lowers wheel torque.
  var clutch_torque=lerpf(clampf(ratio[1]/ratio[gear],.19,1.),1.,smoothstep(.20,.65,frac))
  drive*=clutch_torque*(1.-smoothstep(.988,1.015,frac))
 var decel=brake*grip*1.18
 var static_f=[0.51,0.53,0.40,0.54,0.50][car]
 pitch=lerpf(pitch,(min(decel,grip)-min(drive,grip*0.63))*0.015,DT*8)
 var front=clamp(static_f+pitch,0.29,0.75)
 var rear=1-front
 var fa=steer-atan2(lateral+spin*wb*(1-static_f),v)
 var ra=-atan2(lateral-spin*wb*static_f,v)
 skid=clamp((max(abs(fa),abs(ra))-0.09)*5,0,1)*min(speed/12,1)
 var drive_share=0.0
 if car==3:
  drive_share=clampf(0.43-0.22*smoothstep(3.,36.,speed)+0.12*smoothstep(0.08,0.24,abs(ra)),0.12,0.50)
 var fx=decel*0.64-drive*drive_share
 var rx=drive*(1.0-drive_share)-decel*0.36
 var fc=front*grip*[0.98,0.93,1.02,0.94,0.95][car]
 var cornering=smoothstep(.046,.158,abs(fa))*smoothstep(5.,12.,speed)
 var freedom=1.-aid(2)
 var transition=cornering*freedom
 var lift_effect=throttle_lift*[.23,.14,.21,.10,.17][car]
 var power_effect=gas*[.115,.225,.083,.055,.21][car]
 var rc=rear*grip*[1.035,1.045,1.10,1.08,1.055][car]*(1.-transition*(lift_effect+power_effect))
 var fy=fc*tanh(fa*13)*(1-0.19*smoothstep(0.135,0.37,abs(fa)))
 var ry=rc*tanh(ra*[13.8,13.5,15.,14.0,14.0][car])*(1-[.14,.17,.10,.11,.16][car]*smoothstep(.14,.42,abs(ra)))
 if fx>=0:
  fx=min(fx,lerpf(fc*1.5,sqrt(max(0,fc*fc-0.84*fy*fy))*0.98,aid(3)))
 else:
  var front_limit=sqrt(max(0.,fc*fc-fy*fy))*0.96
  fx=-min(-fx,front_limit+freedom*max(0.,-fx-front_limit))
  fx=max(-fc,fx)
 if rx>0:
  var safe_drive=sqrt(max(0,rc*rc-0.97*ry*ry))*0.94
  var over=max(0.,rx-safe_drive)
  var allowed=freedom*over
  rx=min(rx,safe_drive)+allowed
  wheelspin=approach(wheelspin,clamp(allowed/rc*1.8,0.,1.),4.0)
 else:
  wheelspin=approach(wheelspin,0.,5.)
  rx=max(rx,-lerpf(rc*1.5,sqrt(max(0,rc*rc-0.85*ry*ry))*0.98,aid(3)))
 fy*=sqrt(max(0.035,1-pow(fx/fc,2)))
 ry*=sqrt(max(.04,1-pow(rx/rc,2)))
 rx=clamp(rx,-rc,rc)
 sa_front=lerpf(sa_front,rad_to_deg(abs(fa)),DT*13)
 sa_rear=lerpf(sa_rear,rad_to_deg(abs(ra)),DT*13)
 load_f=lerpf(load_f,min(1,sqrt(fy*fy+fx*fx)/fc),DT*14)
 load_r=lerpf(load_r,min(1,sqrt(ry*ry+rx*rx)/rc),DT*14)
 lateral_g=lerpf(lateral_g,(fy+ry)/9.81,DT*9)
 slip_angle=rad_to_deg(atan2(lateral,v))
 var loose=abs(slip_angle)>6. and sa_rear>7. and speed>7. and abs(spin)>.19 and !grass
 drift_age=clamp(drift_age+DT*(1. if loose else -2.),0.,.28)
 drifting=drift_age>.105
 if drifting: drift_peak=max(drift_peak,abs(slip_angle))
 travel+=speed*DT
 var slope=(heights[(idx+2)%n]-heights[posmod(idx-2,n)])/8
 var drag=0.16+[0.00053,0.00042,0.00048,0.00051,0.00044][car]*speed*speed+abs(fy*sin(steer))+9.81*slope+(.62+.022*speed if grass else 0.0)
 speed=max(0,speed+DT*(clamp(rx,-rc,rc)-min(fc,fx)-drag+spin*lateral))
 lateral+=DT*(fy+ry-spin*speed)
 spin+=DT*(((1-static_f)*fy-static_f*ry)*[3.6,3.6,3.6,3.18,3.75][car]/wb-spin*[0.32,0.32,0.32,0.55,0.39][car])
 if speed<3:
  spin=lerpf(speed*tan(steer)/wb,spin,speed/3)
  lateral=lerpf(spin*wb*static_f,lateral,speed/3)
 var desired=clamp(speed*tan(steer)/wb,-grip/v,grip/v)
 spin+=DT*aid(2)*(8.0 if level==0 else 2.5)*(desired-spin) if level==0 or abs(spin)>abs(desired) else 0.0
 lateral*=1.0-DT*aid(2)*(3.0 if level==0 else 0.85)
 if level!=0:
  var excess=max(0.,abs(spin)-grip/v)
  spin-=DT*sign(spin)*excess*aid(2)*smoothstep(3.,15.,abs(slip_angle))*5.2
 yaw+=spin*DT
 pos+=(f*speed+r*lateral)*DT
 var best=idx
 for j in range(idx-2,idx+3):
  if pos.distance_squared_to(p(j))<pos.distance_squared_to(p(best)): best=j
 advance+=best-idx
 idx=posmod(best,n)
 offset=(pos-p(idx)).dot(direction(idx).rotated(PI/2))
 if abs(offset)>8: invalid=true

 timer+=DT
 total+=DT
 while advance>=splits.size()*10:
  if splits.size()<ghost.size(): delta_time=timer-ghost[splits.size()]/1000.0
  splits.append(roundi(timer*1000))
 if practice and advance>410:
  ready_time=0
  speed=0
  mode="retry"
  return
 if advance>=n:
  times.append(timer if !invalid else -timer)
  var lap_log=lap_history_for(record)
  lap_log.push_front([Time.get_datetime_string_from_system(false,true).substr(5,11),times.size(),roundi(times[-1]*1000)])
  lap_log.resize(min(10,lap_log.size()))
  cfg.set_value(record,"lap_history",lap_log)
  if !invalid and (prev==0 or timer<prev):
   prev=timer
   ghost=splits
   cfg.set_value(record,"splits",ghost)
   cfg.set_value(record,"lap",roundi(timer*1000))
  if times.size()>=laps:
   mode="finish"
   var history=cfg.get_value(record,"history",[])
   var item=[Time.get_datetime_string_from_system(false,true).substr(5,11),roundi(total*1000)]
   for mark in times: item.append(roundi(mark*1000))
   history.push_front(item)
   history.resize(min(10,history.size()))
   cfg.set_value(record,"history",history)
   if times.min()>0 and (oldtotal==0 or total<oldtotal): cfg.set_value(record,"total",roundi(total*1000))
  cfg.save("user://results.cfg")
  advance-=n
  splits=[]
  timer=0
  invalid=false
func clear_slip():
 wheelspin=0.
 throttle_lift=0.
 slip_angle=0.
 drifting=false
 drift_age=0.
 rev_match=0.
func recover():
 clear_slip()
 pedal_touches.clear()
 menu_finger=-1
 pitch=0.
 lateral_g=0.
 load_f=0.
 load_r=0.
 ready_time=1
 acc=0.
 brake_warning=0.
 pending_shift=0
 shift_notice=0.
 gear_time=0.
 gear=1
 rpm=900
 shift=0
 gas=0
 brake=0
 steer=0
 sa_front=0
 sa_rear=0
 motor.sync(shift_id)
 pos=p(idx)
 yaw=direction(idx).angle()
 speed=0
 lateral=0
 spin=0
 offset=0
 invalid=true
var racing=PackedFloat32Array()
var guide=MeshInstance3D.new()
var guide_mat
func plan_line():
 racing.resize(n)
 racing.fill(0)
 var curvature=PackedFloat32Array()
 curvature.resize(n)
 for i in n:
  curvature[i]=direction(i-4).angle_to(direction(i+4))/16
 for span in [36,24,15,9,6,4,3,2]:
  for cycle in 6:
   var next=racing.duplicate()
   for i in n:
    var left=posmod(i-span,n)
    var right=(i+span)%n
    var bend=curvature[i]*2-curvature[left]-curvature[right]
    var ideal=(racing[left]+racing[right])*0.5+bend*span*span*0.21
    next[i]=clamp(lerpf(racing[i],ideal,0.37),-4.1,4.1)
   racing=next
 for cycle in 12:
  var copy=racing.duplicate()
  for i in n: copy[i]=(racing[posmod(i-3,n)]+2*racing[i]+racing[(i+3)%n])*0.25
  racing=copy
func intensity(i,dist):
 var decel=0.0
 for k in range(0,126,3):
  var target=corners[(i+k)%n]
  decel=max(decel,(speed*speed-target*target)/(2*max(5,dist+2*k)))
 var urgency=decel/[9.6,10.3,12.6,10.8,10.7][car]
 var zone=smoothstep(-5.0,0.0,speed-limits[i])
 return clamp(urgency*zone,0,1)
func draw_guide():
 guide.visible=level!=2 and mode!="menu"
 if !guide.visible: return
 if idx==last_line and last_speed==int(speed*3): return
 if last_line!=-1 and Engine.get_process_frames()%2!=0: return
 last_line=idx
 last_speed=int(speed*3)
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var u=0.
 for q in range(-3,100):
  var i=posmod(idx+q,n)
  var j=(i+1)%n
  if q<42 or q%2==0: u=intensity(i,q*2)
  var col=Color("ffde19").lerp(Color("ff1510"),smoothstep(0.0,0.87,u))
  st.set_color(col)
  var w=0.165
  var a=linepoint(i,racing[i]-w,0.11)
  var b=linepoint(i,racing[i]+w,0.11)
  var c=linepoint(j,racing[j]+w,0.11)
  var d=linepoint(j,racing[j]-w,0.11)
  for vtx in [a,b,c,a,c,d]: st.add_vertex(vtx)
 guide.mesh=st.commit()
var meshgen
func xyz(a,h):
 return Vector3(a.x,h,a.y)
func linepoint(i,w,h=0):
 return xyz(p(i)+direction(i).rotated(PI/2)*w,heights[posmod(i,n)]+h)
func quad(a,b,c,d,col):
 meshgen.set_color(col)
 for pt in [a,b,c,a,c,d]: meshgen.add_vertex(pt)
func strip(i,j,w,z,h,k,col):
 quad(linepoint(i,w,h),linepoint(i,z,k),linepoint(j,z,k),linepoint(j,w,h),col)
func mat(col):
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.albedo_color=col
 return m
func box(parent,size,at,col):
 var b=MeshInstance3D.new()
 b.mesh=BoxMesh.new()
 b.mesh.size=size
 b.position=at
 b.material_override=mat(Color(col))
 if mobile_mode:
  b.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
  b.material_override.roughness=.76
 parent.add_child(b)
 return b
func build():
 last_line=-1
 if track==built_track:
  world.visible=true
  return
 built_track=track
 plan_line()
 scenery_init()
 for obj in world.get_children(): obj.queue_free()
 var ground=MeshInstance3D.new()
 var ground_mesh=PlaneMesh.new()
 ground_mesh.size=Vector2(12000,12000)
 ground.mesh=ground_mesh
 ground.position.y=Array(heights).min()-3.0
 ground.material_override=mat(Color("6f884c"))
 world.add_child(ground)
 meshgen=SurfaceTool.new()
 meshgen.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(0,n,2):
  var j=min(i+2,n)
  meshgen.set_color(Color("565558"))
  for corner in [0,1,2,0,2,3]:
   var seg=i if corner<2 else j
   var w=7 if corner==1 or corner==2 else -7
   meshgen.set_uv(Vector2(w-racing[seg%n],seg*2.0))
   meshgen.set_uv2(Vector2(1,clamp(abs(direction(seg-4).angle_to(direction(seg+4)))*5,0,1)))
   meshgen.add_vertex(linepoint(seg,w))
  meshgen.set_uv2(Vector2.ZERO)
  for side in [-1,1]:
   strip(i,j,6.48*side,6.65*side,0.022,0.022,Color.WHITE)
   var bend=direction(i-3).angle_to(direction(i+3))
   if abs(bend)>0.036:
    strip(i,j,6.7*side,7.55*side,0.01,0.07,Color("e74934") if i%4 else Color("fff2ca"))
   strip(i,j,7*side,13*side,-0.015,-0.09,Color("779448") if i%8 else Color("7e9a4b"))
   strip(i,j,13*side,76*side,-0.09,-1.05,Color("738d4a"))
   if abs(bend)>.095:
    strip(i,j,8.5*side,13*side,-0.025,-0.09,Color("bcb4a1"))
  if i%128==126 and n-i>24: commit_zone()
 for i in 16:
  strip(0,1,-6.4+i*0.8,-5.6+i*0.8,0.035,0.035,Color.WHITE if i%2 else Color.BLACK)
 commit_zone()
 add_track_decor()
 if mobile_mode:
  var sun=DirectionalLight3D.new()
  sun.rotation_degrees=Vector3(-48.,-38.,0.)
  sun.light_energy=.95
  sun.light_color=Color("fff1db")
  world.add_child(sun)
 quality_set(quality)
 cam_yaw=yaw
func toggle_view():
 view=1-view
 cfg.set_value("display","camera_view",view)
 cfg.save("user://results.cfg")
 if mode=="drive" or mode=="pause": camera_update()

func ensure_rear_model():
 if rear_model_car==car and is_instance_valid(rear_model): return
 if is_instance_valid(rear_model):
  body.remove_child(rear_model)
  rear_model.queue_free()
 rear_model=preload("res://rear_car.gd").new()
 body.add_child(rear_model)
 rear_model.build(car,read_image("res://show%d_4.png"%car))
 rear_model_car=car

func camera_update():
 draw_guide()
 var f=Vector2.from_angle(yaw)
 var grade=(heights[(idx+4)%n]-heights[posmod(idx-4,n)])/16
 var h=heights[idx]+grade*(pos-p(idx)).dot(direction(idx))
 var d=xyz(f,grade).normalized()
 body.position=xyz(pos,h)
 body.look_at(body.position+d)
 body.visible=view==1
 if !ready_time: cam_yaw=yaw
 cam_yaw=lerp_angle(cam_yaw,yaw,1-exp(-get_process_delta_time()*6.5))
 if view==1:
  ensure_rear_model()
  rear_model.animate(speed,brake,get_process_delta_time())
  var chase=xyz(Vector2.from_angle(cam_yaw),0.)
  cam.position=body.position-chase*6.3+Vector3.UP*2.05
  cam.look_at(body.position+chase*3.5+Vector3.UP*.85)
  cam.fov=58.+speed*.045
 else:
  cam.position=body.position+Vector3.UP*1.41-xyz(f.rotated(PI/2),0)*.36
  cam.look_at(cam.position+d-Vector3.UP*(0.231+0.014*brake))
  cam.rotate_object_local(Vector3.FORWARD,clamp(-spin*speed*0.0015,-0.025,0.025))
  cam.fov=57.5+speed*0.052
 crt.set_shader_parameter("heading",yaw)
 if view==0:
  crt.set_shader_parameter("horizon",108.0-108.0*(0.231+0.014*brake-grade)/tan(deg_to_rad(cam.fov/2)))
 else:
  var look=-cam.transform.basis.z
  crt.set_shader_parameter("horizon",108.+108.*look.y/maxf(.01,Vector2(look.x,look.z).length())/tan(deg_to_rad(cam.fov/2.)))
func key(k):
 return float(Input.is_key_pressed(k))
func _process(dt):
 if mobile_mode:
  update_mobile_layout()
  calibration_flash=maxf(0.,calibration_flash-dt)
 pace_control(dt)
 pace+=dt
 counter+=1
 if pace>=.5:
  frame_rate=roundi(counter/pace)
  counter=0
  pace=0

 if mode=="drive":
  var turn=key(controls_keys.right)-key(controls_keys.left)
  var throttle=key(controls_keys.throttle)
  var stop=key(controls_keys.brake)
  if pad_active():
   turn=mobile_pad.steer()
   throttle=mobile_pad.strength(2)
   stop=mobile_pad.strength(3)
  elif mobile_mode:
   turn=mobile_steering.update(Input.get_gravity(),Input.get_accelerometer(),Input.get_gyroscope(),dt)
   throttle=maxf(throttle,mobile_pedal("gas"))
   stop=maxf(stop,mobile_pedal("brake"))
  elif Input.get_connected_joypads().size():
   var pad=Input.get_connected_joypads()[0]
   var axis=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
   if abs(axis)>0.09: turn=sign(axis)*pow((abs(axis)-0.09)/0.91,1.45)
   throttle=max(throttle,Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT))
   stop=max(stop,Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT))
  if start_countdown>0.:
   start_countdown=maxf(0.,start_countdown-dt)
   update_start_lamps()
   if start_countdown==0.:
    ready_time=1
    go_flash=1.5
    camera_update()
    hud.queue_redraw()
    return
  elif throttle>0.02: ready_time=1
  if ready_time and start_countdown==0.:
   acc+=min(dt,0.1)
   while acc>=DT and mode=="drive":
    step(turn,throttle,stop)
    acc-=DT
  go_flash=maxf(0.,go_flash-dt)
  final_lap_notice=maxf(0.,final_lap_notice-dt)
  if ready_time and not practice and not final_lap_shown and times.size()==laps-1 and go_flash==0.:
   final_lap_shown=true
   final_lap_notice=3.
  camera_update()
 if mode=="menu":
  enter_showroom()
  update_showroom()
 cabin_frame(dt)
 sound_msg=max(0.,sound_msg-dt)
 var pb=sound.get_stream_playback() if sound.playing else null
 if pb:
  var count=pb.get_frames_available()
  if count>0: pb.push_buffer(motor.render(count,self))
 hud.queue_redraw()
func pad_active():
 return mobile_mode and mobile_pad.device>=0

func pad_connection(id,connected):
 if connected:
  if pad_active(): return
  mobile_pad.device=id
  if mode=="menu": selected=1
  if mobile_layout_open: close_mobile_layout(false)
 elif mobile_pad.device==id:
  mobile_pad.device=-1
  for other in Input.get_connected_joypads():
   if other!=id:
    mobile_pad.device=other
    break
  if mode=="drive": mode="pause"
 else: return
 mobile_pad.load_triggers(cfg)
 mobile_pad.held.clear()
 mobile_pad.waiting=-1
 pedal_touches.clear()
 menu_finger=-1
 show_drag=false
 mobile_steering.reset()
 brake_warning=0.
 gas=0.
 brake=0.

func _notification(what):
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
  pedal_touches.clear()
  menu_finger=-1
  layout_drag_control=""
  layout_drag_finger=-1
  if mode=="drive": mode="pause"
 elif mobile_mode and what==NOTIFICATION_WM_GO_BACK_REQUEST:
  pedal_touches.clear()
  menu_finger=-1
  if mobile_pad.opened:
   if mobile_pad.waiting>=0: mobile_pad.waiting=-1
   else: mobile_pad.opened=false
  elif mobile_layout_open: close_mobile_layout(false)
  elif mode=="drive": mode="pause"
  elif mode in ["pause","finish","retry"]: mode="menu"
  elif history_open: history_open=false
  elif settings_open: settings_open=false
func begin():
 mobile_pad.result_focus=0
 leave_showroom()
 load_track()
 build()
 reset()
 start_countdown=3.
 last_light_stage=-1
 update_start_lamps()
 mode="drive"
 camera_update()
func change(d):
 match selected:
  0: track=posmod(track+d,TRACKS.size())
  1:
   car=posmod(car+d,CARS.size())
  2: level=posmod(level+d,3)
  3: laps=[1,3,5][posmod([1,3,5].find(laps)+d,3)]
  4: set_quality((quality+d+4)%4)
  5:
   manual_transmission=!manual_transmission
   cfg.set_value("controls","manual_transmission",manual_transmission)
   cfg.save("user://results.cfg")
func set_quality(q):
 quality_set(q)
 cfg.set_value("display","v06_quality",quality)
 cfg.save("user://results.cfg")
func drill(k):
 if track!=0 or mode=="menu":
  track=0
  begin()
 reset()
 practice=k
 idx=288 if k==3 else 255
 advance=idx
 pos=p(idx)
 yaw=direction(idx).angle()
 cam_yaw=yaw
 speed=[0.,50.,130.,56.][k]/3.6
 gear=[1,2,3,1][k]
 rpm=max(900.,speed/(ratios()[gear]*GEAR_SPEED[car])*ENGINE_REDLINE[car])
 ready_time=1
 update_start_lamps()
 mode="drive"
 camera_update()
func _input(e):
 if pad_active() and (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse):
  return
 if keyboard_settings_open:
  if e is InputEventKey and e.pressed and not e.echo:
   if e.keycode==KEY_ESCAPE:
    if key_binding_target!="": key_binding_target=""
    else: close_keyboard_settings(false)
   elif key_binding_target!="": bind_keyboard(e.keycode)
  elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
   keyboard_settings_click(e.position)
  return
 if mobile_mode and mobile_layout_open:
  if e is InputEventScreenTouch:
   layout_pointer(e.position-mobile_offset,e.index,e.pressed and not e.canceled)
  elif e is InputEventScreenDrag:
   layout_drag(e.position-mobile_offset,e.index)
  elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
   layout_pointer(e.position-mobile_offset,-2,e.pressed)
  elif e is InputEventMouseMotion:
   layout_drag(e.position-mobile_offset,-2)
  elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
   close_mobile_layout(false)
  return
 if mobile_mode and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
  mobile_pad.handle(self,e)
  return
 if mobile_mode and mobile_pad.opened and e is InputEventKey:
  if e.pressed and e.keycode==KEY_ESCAPE:
   mobile_pad.waiting=-1
   mobile_pad.opened=false
  return
 if mobile_mode and (e is InputEventScreenTouch or e is InputEventScreenDrag):
  mobile_touch(e)
  return
 if e is InputEventMouseButton or e is InputEventMouseMotion:
  menu_mouse(e)
  return
 if e is InputEventJoypadButton and e.pressed:
  if e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
   request_shift(1 if e.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1)
   return
  if e.button_index==JOY_BUTTON_START or e.button_index==JOY_BUTTON_A:
   if mode=="menu": begin()
   elif mode in ["finish","retry"]: mode="menu"
   else: mode="drive" if mode=="pause" else "pause"
 if !(e is InputEventKey and e.pressed and !e.echo): return
 var k=e.keycode
 if k==controls_keys.view and mode in ["drive","pause"]:
  toggle_view()
  return
 if k in [controls_keys.downshift,controls_keys.upshift] and mode=="drive":
  request_shift(1 if k==controls_keys.upshift else -1)
  return
 if k==KEY_F5: minimal=!minimal
 if k==KEY_F6:
  drill(3)
  return
 if k==KEY_F7:
  muted=!muted
  sound_msg=1.6
  return
 if k in [KEY_F2,KEY_F3]:
  drill(1 if k==KEY_F2 else 2)
  return
 if mode=="retry":
  if k in [KEY_ESCAPE,KEY_M]: mode="menu"
  if k in [controls_keys.recover,KEY_ENTER]: drill(practice)
  return
 if k==KEY_F4:
  set_quality((quality+1)%4)
  return
 if k==KEY_F11 or (macos_mode and k==KEY_F and e.meta_pressed):
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
 if mode=="menu":
  if k==KEY_H:
   history_open=!history_open
   settings_open=false
   return
  if history_open:
   if k in [KEY_ESCAPE,KEY_ENTER]: history_open=false
   return
  if settings_open:
   if k in [KEY_ESCAPE,KEY_ENTER]: settings_open=false
   return
  var count=6
  if k==KEY_DOWN: selected=(selected+1)%count
  if k==KEY_UP: selected=posmod(selected-1,count)
  if k==KEY_LEFT: change(-1)
  if k==KEY_RIGHT: change(1)
  if k==KEY_ENTER or k==KEY_SPACE: begin()
  if k==KEY_ESCAPE: get_tree().quit()
 elif mode=="drive":
  if k==KEY_ESCAPE or k==controls_keys.pause: mode="pause"
  if k==controls_keys.recover:
   if practice: drill(practice)
   elif start_countdown>0.: begin()
   else: recover()
 else:
  if k==controls_keys.recover:
   if practice: drill(practice)
   else: begin()
  elif k==KEY_M or mode=="finish" and k==KEY_ENTER:
   mode="menu"
   selected=0
  elif mode=="pause" and k in [KEY_ESCAPE,controls_keys.pause,KEY_ENTER]: mode="drive"

func allowed_binding(code):
 return code>0 and code not in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6,KEY_F7,KEY_F11]

func load_keyboard_bindings():
 var saved=cfg.get_value("controls","keyboard",{})
 if not saved is Dictionary: return
 var candidate=KEY_DEFAULTS.duplicate()
 var used=[]
 for action in KEY_DEFAULTS:
  var code=saved.get(action,KEY_DEFAULTS[action])
  if action=="view" and not saved.has(action):
   for fallback in [KEY_V,KEY_C,KEY_B,KEY_X,KEY_Z,KEY_G,KEY_T,KEY_N,KEY_Y]:
    if not fallback in used:
     code=fallback
     break
  if not code is int or not allowed_binding(code) or code in used: return
  candidate[action]=code
  used.append(code)
 controls_keys=candidate

func key_name(code):
 match code:
  KEY_UP: return "↑"
  KEY_DOWN: return "↓"
  KEY_LEFT: return "←"
  KEY_RIGHT: return "→"
 return OS.get_keycode_string(code)

func open_keyboard_settings():
 keyboard_settings_open=true
 keyboard_draft=controls_keys.duplicate()
 key_binding_target=""
 keyboard_message=""

func close_keyboard_settings(save):
 if save:
  cfg.set_value("controls","keyboard",keyboard_draft)
  if cfg.save("user://results.cfg")!=OK:
   cfg.set_value("controls","keyboard",controls_keys)
   keyboard_message="保存失败，请重试"
   return
  controls_keys=keyboard_draft.duplicate()
 keyboard_settings_open=false
 key_binding_target=""

func bind_keyboard(code):
 if not allowed_binding(code):
  keyboard_message="此键保留给系统操作，请选择其他键"
  return
 var previous=keyboard_draft[key_binding_target]
 for action in KEY_DEFAULTS:
  if action!=key_binding_target and keyboard_draft[action]==code:
   keyboard_draft[action]=previous
   break
 keyboard_draft[key_binding_target]=code
 key_binding_target=""
 keyboard_message=""

func keyboard_row(index):
 return Rect2(300+(index/5)*365,144+(index%5)*73,320,64)

func keyboard_settings_click(point):
 if Rect2(330,575,180,52).has_point(point):
  keyboard_draft=KEY_DEFAULTS.duplicate()
  key_binding_target=""
  keyboard_message=""
 elif Rect2(550,575,180,52).has_point(point):
  close_keyboard_settings(false)
 elif Rect2(770,575,180,52).has_point(point):
  close_keyboard_settings(true)
 else:
  var actions=KEY_DEFAULTS.keys()
  for i in actions.size():
   if keyboard_row(i).has_point(point):
    key_binding_target=actions[i]
    keyboard_message=""
    return

func draw_keyboard_settings():
 rect(0,0,1280,720,Color("111923"))
 txt(300,78,"键位设置",34,LIME)
 txt(300,116,"点击要修改的功能，再按下新的按键",20,SOFT)
 var actions=KEY_DEFAULTS.keys()
 for i in actions.size():
  var action=actions[i]
  var row=keyboard_row(i)
  rect(row.position.x,row.position.y,row.size.x,row.size.y,Color("22303d" if key_binding_target==action else "202833"))
  txt(row.position.x+16,row.position.y+42,KEY_LABELS[action],23)
  menu_button(Rect2(row.position.x+178,row.position.y+10,130,50),"按键…" if key_binding_target==action else key_name(keyboard_draft[action]),key_binding_target==action)
 txt(300,533,keyboard_message if keyboard_message!="" else "重复键位自动交换，Esc 仍可暂停",17,SOFT)
 menu_button(Rect2(330,575,180,52),"恢复默认")
 menu_button(Rect2(550,575,180,52),"取消")
 menu_button(Rect2(770,575,180,52),"保存",true)

func update_mobile_layout():
 var visible=get_viewport().get_visible_rect().size
 mobile_offset=Vector2(maxf(0.,(visible.x-1280.)*.5),maxf(0.,(visible.y-720.)*.5))
 mobile_screen.position=mobile_offset
 hud.position=mobile_offset
 mobile_background.size=visible

func mobile_pedal(pedal):
 return 1. if pedal in pedal_touches.values() else 0.

func mobile_default_bounds(control):
 var left=20.-mobile_offset.x
 var right=1110.+mobile_offset.x
 var secondary_y=230. if manual_transmission or mobile_layout_open else 152.
 match control:
  "brake": return Rect2(left,24,150,118)
  "gas": return Rect2(right,24,150,118)
  "down": return Rect2(left,152,150,66)
  "up": return Rect2(right,152,150,66)
  "pause": return Rect2(left,secondary_y,150,54)
  "calibrate": return Rect2(right,secondary_y,150,54)
  "recover": return Rect2(left,secondary_y+66.,150,54)
  "view": return Rect2(right,secondary_y+66.,150,54)
 return Rect2()

func mobile_layout_frame():
 return Rect2(-mobile_offset,Vector2(1280,720)+mobile_offset*2.)

func mobile_layout_limits(size):
 var frame=mobile_layout_frame()
 return Rect2(frame.position+Vector2(8,8),frame.size-size-Vector2(16,16))

func mobile_bounds(control):
 var bounds=mobile_default_bounds(control)
 var positions=mobile_layout_draft if mobile_layout_open else mobile_layout_positions
 if positions.has(control):
  var limits=mobile_layout_limits(bounds.size)
  bounds.position=limits.position+positions[control]*limits.size
 elif control=="view" and not positions.is_empty():
  var limits=mobile_layout_limits(bounds.size)
  var candidates=[bounds.position]
  for y in range(0,7):
   for x in range(0,9):
    candidates.append(limits.position+limits.size*Vector2(x/8.,y/6.))
  for candidate in candidates:
   var proposed=Rect2(candidate,bounds.size)
   var occupied=false
   for other in MOBILE_BUTTONS:
    if other!="view" and proposed.grow(3.).intersects(mobile_bounds(other)):
     occupied=true
     break
   if not occupied: return proposed
 return bounds

func layout_normalized(bounds):
 var limits=mobile_layout_limits(bounds.size)
 return ((bounds.position-limits.position)/limits.size).clamp(Vector2.ZERO,Vector2.ONE)

func open_mobile_layout():
 mobile_layout_open=true
 mobile_layout_draft=mobile_layout_positions.duplicate()
 layout_drag_control=""
 layout_drag_finger=-1
 layout_save_failed=false
 menu_finger=-1
 pedal_touches.clear()

func close_mobile_layout(save):
 if save:
  cfg.set_value("controls","mobile_layout",mobile_layout_draft)
  if cfg.save("user://results.cfg")!=OK:
   cfg.set_value("controls","mobile_layout",mobile_layout_positions)
   layout_save_failed=true
   return
  mobile_layout_positions=mobile_layout_draft.duplicate()
 mobile_layout_open=false
 mobile_layout_draft={}
 layout_drag_control=""
 layout_drag_finger=-1
 menu_finger=-1

func layout_preview():
 var frame=mobile_layout_frame()
 var area=Rect2(frame.position+Vector2(24,92),frame.size-Vector2(48,176))
 var factor=minf(area.size.x/frame.size.x,area.size.y/frame.size.y)
 var size=frame.size*factor
 return Rect2(area.get_center()-size*.5,size)

func layout_to_preview(point):
 var frame=mobile_layout_frame()
 var preview=layout_preview()
 return preview.position+(point-frame.position)*preview.size/frame.size

func layout_from_preview(point):
 var frame=mobile_layout_frame()
 var preview=layout_preview()
 return frame.position+(point-preview.position)*frame.size/preview.size

func layout_button_bounds(control):
 var bounds=mobile_bounds(control)
 return Rect2(layout_to_preview(bounds.position),bounds.size*layout_preview().size/mobile_layout_frame().size)

func layout_footer(x):
 return Rect2(x,mobile_layout_frame().end.y-66.,170,48)

func layout_pointer(point,finger,pressed):
 if not pressed:
  if finger==layout_drag_finger:
   layout_drag_control=""
   layout_drag_finger=-1
  return
 if layout_drag_control!="": return
 if layout_footer(365).has_point(point):
  mobile_layout_draft.clear()
  layout_save_failed=false
  return
 if layout_footer(555).has_point(point):
  close_mobile_layout(false)
  return
 if layout_footer(745).has_point(point):
  close_mobile_layout(true)
  return
 for control in MOBILE_BUTTONS:
  if layout_button_bounds(control).has_point(point):
   layout_drag_control=control
   layout_drag_finger=finger
   layout_drag_offset=layout_from_preview(point)-mobile_bounds(control).position
   return

func layout_drag(point,finger):
 if finger!=layout_drag_finger or layout_drag_control=="": return
 var bounds=mobile_bounds(layout_drag_control)
 var limits=mobile_layout_limits(bounds.size)
 bounds.position=(layout_from_preview(point)-layout_drag_offset).clamp(limits.position,limits.end)
 for other in MOBILE_BUTTONS:
  if other!=layout_drag_control and bounds.grow(3.).intersects(mobile_bounds(other)): return
 for control in MOBILE_BUTTONS:
  if not mobile_layout_draft.has(control):
   mobile_layout_draft[control]=layout_normalized(mobile_bounds(control))
 mobile_layout_draft[layout_drag_control]=layout_normalized(bounds)
 layout_save_failed=false

func draw_mobile_layout_editor():
 var frame=mobile_layout_frame()
 var preview=layout_preview()
 rect(frame.position.x,frame.position.y,frame.size.x,frame.size.y,Color("151c26"))
 txt(frame.position.x+30,frame.position.y+42,"按键布局",31,LIME)
 txt(frame.position.x+30,frame.position.y+72,"拖动任意按钮，保存后生效",20,SOFT)
 hud.draw_rect(preview,Color("10151e"))
 var cockpit_area=Rect2(layout_to_preview(Vector2.ZERO),Vector2(1280,720)*preview.size/frame.size)
 hud.draw_rect(cockpit_area,Color("344957"))
 var dashboard=Rect2(cockpit_area.position+Vector2(0,cockpit_area.size.y*.52),Vector2(cockpit_area.size.x,cockpit_area.size.y*.48))
 hud.draw_texture_rect(panels[car],dashboard,false,Color(.62,.62,.62))
 hud.draw_rect(preview,Color("8295a5"),false,1.)
 for control in MOBILE_BUTTONS:
  var accent=Color("e47265") if control=="brake" else (Color("58c9b4") if control=="gas" else Color("9babbd"))
  mobile_button(layout_button_bounds(control),MOBILE_BUTTONS[control],accent,layout_drag_control==control)
 menu_button(layout_footer(365),"恢复默认")
 menu_button(layout_footer(555),"取消")
 menu_button(layout_footer(745),"保存",true)
 if layout_save_failed: txt(932,mobile_layout_frame().end.y-34.,"保存失败，请重试",17,HOT)

func mobile_touch(event):
 var point=event.position-mobile_offset
 if mode=="drive":
  if event is InputEventScreenTouch:
   if not event.pressed or event.canceled:
    pedal_touches.erase(event.index)
    if menu_finger==event.index: menu_finger=-1
    return
   if mobile_bounds("pause").has_point(point):
    pedal_touches.clear()
    menu_finger=-1
    mode="pause"
   elif mobile_bounds("calibrate").has_point(point):
    mobile_steering.reset()
    calibration_flash=1.5
   elif mobile_bounds("gas").has_point(point):
    pedal_touches[event.index]="gas"
   elif mobile_bounds("brake").has_point(point):
    pedal_touches[event.index]="brake"
   elif manual_transmission and mobile_bounds("down").has_point(point):
    request_shift(-1)
   elif manual_transmission and mobile_bounds("up").has_point(point):
    request_shift(1)
   elif mobile_bounds("view").has_point(point):
    toggle_view()
   elif mobile_bounds("recover").has_point(point):
    if start_countdown>0.: begin()
    else: recover()
  return
 if event is InputEventScreenTouch:
  if event.pressed and not event.canceled and menu_finger==-1:
   menu_finger=event.index
  elif event.index!=menu_finger: return
  if not event.pressed or event.canceled: menu_finger=-1
  var mouse_event=InputEventMouseButton.new()
  mouse_event.button_index=MOUSE_BUTTON_LEFT
  mouse_event.pressed=event.pressed and not event.canceled
  mouse_event.position=point
  menu_mouse(mouse_event)
 elif event.index==menu_finger:
  var drag=InputEventMouseMotion.new()
  drag.position=point
  drag.relative=event.relative
  menu_mouse(drag)

func mobile_button(bounds,label,accent,pressed=false):
 var panel=StyleBoxFlat.new()
 panel.bg_color=Color(accent.r,accent.g,accent.b,.79) if pressed else Color(.055,.08,.12,.73)
 panel.border_color=Color(accent.r,accent.g,accent.b,.94)
 panel.set_border_width_all(2)
 panel.set_corner_radius_all(14)
 hud.draw_style_box(panel,bounds)
 var pixels=28 if bounds.size.y>80 else 20
 var width=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
 txt(bounds.get_center().x-width*.5,bounds.get_center().y+pixels*.34,label,pixels,Color.WHITE)

func draw_mobile_controls():
 mobile_button(mobile_bounds("brake"),"刹车",Color("e47265"),mobile_pedal("brake")>0.)
 mobile_button(mobile_bounds("gas"),"油门",Color("58c9b4"),mobile_pedal("gas")>0.)
 if manual_transmission:
  mobile_button(mobile_bounds("down"),"− 降挡",Color("9babbd"))
  mobile_button(mobile_bounds("up"),"+ 升挡",Color("9babbd"))
 mobile_button(mobile_bounds("pause"),"暂停",Color("9babbd"))
 mobile_button(mobile_bounds("calibrate"),"校准",Color("9babbd"),calibration_flash>0.)
 mobile_button(mobile_bounds("recover"),"回正",Color("9babbd"))
 mobile_button(mobile_bounds("view"),"视角",Color("9babbd"))
 if not mobile_steering.calibrated or calibration_flash>0.:
  rect(453,283,374,42,Color("101920de"))
  txt(482,310,"保持手机中正" if not mobile_steering.calibrated else "转向已校准",20,LIME)

const INK=Color("081018f1")
const LIME=Color("ffe05e")
const SOFT=Color("acccdb")
func rect(x,y,w,h,c=INK):
 hud.draw_rect(Rect2(x,y,w,h),c)
func txt(x,y,s,size=20,c=Color.WHITE):
 hud.draw_string(font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func digits(x,y,s,c):
 txt(x,y+41,s,46,c)
func clock(t):
 if t==0: return "--:--.---"
 var ms=roundi(abs(t)*1000)
 return "%02d:%02d.%03d"%[ms/60000,(ms/1000)%60,ms%1000]
var cached_map_track=-1
var cached_map_box=Rect2()
var cached_map_points=PackedVector2Array()
var cached_map_center=Vector2.ZERO
var cached_map_scale=1.0
var cached_map_start=Vector2.ZERO
var cached_map_tangent=Vector2.RIGHT
func mapdraw(x,y,w,h):
 var bounds_screen=Rect2(x,y,w,h)
 if cached_map_track!=track or cached_map_box!=bounds_screen:
  cached_map_track=track
  cached_map_box=bounds_screen
  var bounds=Rect2(p(0),Vector2.ZERO)
  for i in range(0,n,2): bounds=bounds.expand(p(i))
  cached_map_center=bounds.get_center()
  var radius=1.
  for i in range(0,n,2): radius=maxf(radius,p(i).distance_to(cached_map_center))
  cached_map_scale=(minf(w,h)*.5-10.)/radius
  cached_map_points.clear()
  for i in range(0,n,2):
   var point=(p(i)-cached_map_center)*cached_map_scale
   if cached_map_points.is_empty() or point.distance_squared_to(cached_map_points[-1])>=2.25:
    cached_map_points.append(point)
  cached_map_points.append(cached_map_points[0])
  cached_map_start=(p(0)-cached_map_center)*cached_map_scale
  cached_map_tangent=direction(0).normalized()
 var angle=-yaw-PI/2.
 hud.draw_set_transform(bounds_screen.get_center(),angle)
 hud.draw_polyline(cached_map_points,Color(.035,.06,.085,.30),6.,true)
 hud.draw_polyline(cached_map_points,Color(.94,.97,1.,.70),3.6,true)
 var across=cached_map_tangent.rotated(PI/2.)
 var along=cached_map_tangent
 var origin=cached_map_start-across*8.-along*3.
 for row in 2:
  for col in 4:
   var point=origin+across*(col*4.)+along*(row*3.)
   poly([point,point+across*4.,point+across*4.+along*3.,point+along*3.],Color(.98,.99,1.,.92) if (row+col)%2==0 else Color(.07,.10,.14,.92))
 hud.draw_set_transform(Vector2.ZERO)
 var player=bounds_screen.get_center()+((pos-cached_map_center)*cached_map_scale).rotated(angle)
 var arrow=PackedVector2Array([player+Vector2(0,-8),player+Vector2(5.5,5),player+Vector2(0,2),player+Vector2(-5.5,5)])
 hud.draw_colored_polygon(arrow,LIME)
 arrow.append(arrow[0])
 hud.draw_polyline(arrow,Color(.03,.06,.09,.95),1.6,true)
func lap_difference(i):
 if i==0: return ""
 return "%+.3f 秒"%(absf(times[i])-absf(times[i-1]))
func paint():
 if n==0: return
 if mobile_layout_open:
  draw_mobile_layout_editor()
  return
 if keyboard_settings_open:
  draw_keyboard_settings()
  return
 if mode=="menu":
  guide.visible=false
  if history_open:
   rect(0,0,1280,720,INK)
   txt(65,78,("最近单圈" if history_lap_view else "最近十场")+"   /   "+TRACKS[track]+"    "+CARS[car]+"    "+LEVEL[level]+"    "+str(laps)+" 圈    "+("手动挡" if manual_transmission else "自动挡"),24,LIME)
   var hist=cfg.get_value(category(),"history",[])
   var best=cfg.get_value(category(),"total",0)
   txt(66,131,"最佳单圈   "+clock(cfg.get_value(category(),"lap",0)/1000.0)+"       最佳总成绩   "+clock(best/1000.0),21)
   if history_lap_view:
    txt(66,189,"日期                     圈次                单圈用时                有效性",18,SOFT)
    var lap_log=lap_history_for(category())
    if lap_log.is_empty(): txt(65,252,"当前设置暂无单圈记录",22)
    for j in lap_log.size():
     var entry=lap_log[j]
     var y=231+40*j
     txt(66,y,entry[0],17)
     txt(239,y,"第 %d 圈"%entry[1],17)
     txt(385,y,clock(entry[2]/1000.),17,Color.SALMON if entry[2]<0 else SOFT)
     txt(595,y,"无效" if entry[2]<0 else "有效",17,Color.SALMON if entry[2]<0 else MINT)
   else:
    txt(66,189,"日期                     总用时             与最佳差距          各圈用时",18,SOFT)
    if hist.is_empty(): txt(65,252,"当前设置暂无完赛记录",22)
    for j in hist.size():
     var row=hist[j]
     var y=231+40*j
     var bad=row.slice(2).min()<0
     txt(66,y,row[0],17)
     txt(239,y,clock(row[1]/1000.)+(" *" if bad else ""),17,Color.SALMON if bad else SOFT)
     txt(385,y,"%+.3f"%((row[1]-best)/1000.) if best else "—",17,LIME)
     for col in range(2,row.size()): txt(548+(col-2)*129,y,clock(row[col]/1000.)+("*" if row[col]<0 else ""),17,Color.SALMON if row[col]<0 else SOFT)
   txt(66,665,"红色和 * 为无效圈，记录实际用时。",18,LIME)
   menu_button(HISTORY_TAB,"比赛记录" if history_lap_view else "单圈记录")
   menu_button(Rect2(1017,620,198,49),"返回菜单",false)
   return
  draw_menu()
  if settings_open: draw_settings()
  return

 race_ui()
 if mobile_mode and mode=="drive":
  if not pad_active(): draw_mobile_controls()
  elif brake_warning>.4:
   rect(438,279,404,46,INK)
   txt(459,310,"刹车输入 %d%%   松开 LT 或到手柄设置校准"%roundi(100*mobile_pad.strength(3)),19,LIME)
 if mode=="retry":
  rect(385,230,510,147)
  txt(426,280,"已驶出赛道" if invalid else "已通过组合弯",27,LIME)
  if practice==3: txt(692,280,"峰值侧滑角  %d°"%roundi(drift_peak),17,MINT)
  txt(426,334,("%s 重试    F2 / F3 换速度    Esc 返回"%key_name(controls_keys.recover)),20)
 if mode in ["pause","finish"]:
  rect(0,0,1280,720,Color("05121b91"))
  txt(325,52,("" if mobile_mode else "F4   ")+QUALITY[quality]+"画质    /    %d × %d    /    %d FPS"%[low.size.x,low.size.y,frame_rate],18,LIME)
  rect(322,72,636,576)
  txt(372,139,"比赛暂停" if mode=="pause" else "计时结果",36,LIME)
  txt(373,182,TRACKS[track]+"    "+CARS[car]+"    "+LEVEL[level]+"    "+("MT" if manual_transmission else "AT"),17,SOFT)
  txt(374,215,"圈次",16,SOFT)
  txt(520,215,"单圈用时",16,SOFT)
  txt(746,215,"较上一圈",16,SOFT)
  for i in times.size():
   var row=249+39*i
   txt(374,row,"第 %d 圈"%(i+1),20)
   txt(520,row,clock(times[i])+("  无效" if times[i]<0 else ""),20,Color.SALMON if times[i]<0 else Color.WHITE)
   var delta=lap_difference(i)
   var tint=SOFT if i==0 else (MINT if absf(times[i])<=absf(times[i-1]) else HOT)
   txt(746,row,delta,20,tint)
  txt(374,465,"总用时    "+clock(total)+("    含无效圈" if times.size() and times.min()<0 else ""),22)
  txt(374,507,"历史最佳总成绩    "+clock(oldtotal),20,SOFT)
  if oldtotal and mode=="finish" and not times.is_empty(): txt(740,507,"%+.3f 秒"%(total-oldtotal),19,LIME)
  menu_button(Rect2(372,544,176,49),"继续" if mode=="pause" else "返回菜单",true)
  menu_button(Rect2(558,544,176,49),"重新比赛")
  menu_button(Rect2(744,544,176,49),"主菜单")
  if pad_active():
   hud.draw_rect(Rect2(369+mobile_pad.result_focus*186,541,182,55),LIME,false,3.)
   txt(375,623,"左右选择    A 确认    Y 重新比赛    B 主菜单",17,SOFT)
   return
  txt(375,623,"轻触按钮继续或重新比赛" if mobile_mode else ("Enter / Esc  继续     %s  重试     M  主菜单"%key_name(controls_keys.recover)),16,SOFT)
  if mode=="pause": menu_button(LAYOUT_PAUSE_BUTTON,"按键布局" if mobile_mode else "键位设置")

func road_mat():
 var matl=ShaderMaterial.new()
 matl.shader=Shader.new()
 matl.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float detail_level;
uniform float mobile_detail;
varying vec3 wp;
void vertex(){wp=VERTEX;}
float hash(vec2 p){vec3 a=fract(p.xyx*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float noise(vec2 p){
 vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
 vec3 c=COLOR.rgb;
 float dist=length(VERTEX);
 vec2 p=wp.xz;
 float detail=1.-smoothstep(6.,55.,dist);
 float grain=(hash(floor(p*78.))-.5)*detail;
 float d=detail_level*.5;
 if(UV2.x>.5){
  float l=abs(UV.x);
  float t=UV.y;
  c+=grain*.119+(noise(p*1.6)-.5)*.060;
  float seam=1.-smoothstep(.008,.028,abs(fract(t/36.)-.5)*36.);
  c*=1.-seam*.11*detail;
  float x=abs(l-.83);
  float marks=(1.-smoothstep(.10,.65,x))*(.5+.38*noise(vec2(l*36.,t*.24)));
  c*=1.-marks*(.12+.19*UV2.y);
  if(detail_level>.5 && detail>.035){
   c+=.089*(noise(p*15.)-.5)*detail;
   c-=.035*smoothstep(.69,.90,noise(p*3.3))*detail;
   c+=.026*(noise(vec2(l*3.,t*.07))-.5);
   c+=.018*(noise(p*.24)-.5);
   if(detail_level>1.5) c*=1.-.21*step(.965,hash(floor(p*51.)))*UV2.y*detail;
  }
  c+=.046*smoothstep(18.,100.,dist);
  if(mobile_detail>.5 && detail_level>1.5){
   float aggregate=noise(p*57.);
   float facet=clamp(noise(p*52.+vec2(.14,-.09))-aggregate,-.5,.5);
   c+=vec3(facet*.105+(aggregate-.5)*.035)*detail;
   float rubber=1.-smoothstep(.08,.39,abs(l-1.06));
   c*=1.-rubber*(.065+.075*UV2.y)*(.7+.3*noise(p*.8));
   c+=.014*pow(max(0.,1.-abs(normalize(VERTEX).y)),4.)*vec3(.9,.95,1.);
  }
 }else if(c.g>c.b*1.18){
  c+=grain*.18+.12*(noise(p*.95)-.5);
  if(detail_level>.5) c+=.15*(noise(p*12.)-.5)*detail;
  if(detail_level>1.5) c=mix(c,c*vec3(.95,1.04,.92),noise(p*.24)*.45);
 }else if(c.r>.77){
  c*=.92+grain*.16;
  if(detail_level>.5)c*=.78+smoothstep(.22,.43,noise(p*6.))*.22;
 }else{
  c*=.83+.16*sin(wp.y*41.);
 }
 if(detail_level>.5){
  float shade=noise(p*.18)+.22*noise(p*.8);
  if(detail_level>1.5) shade+=.14*(noise(p*5.)-.5);
  c*=1.-.07*smoothstep(.738,.81,shade);
 }
 if(detail_level>2.5){
  vec2 shadePos=p+vec2(.55,-.73)*wp.y;
  float dapple=noise(shadePos*.29)+.26*noise(shadePos*1.41)+.17*noise(shadePos*4.9);
  c*=mix(vec3(1.04,1.02,.985),vec3(.91,.93,.94),smoothstep(.8,.90,dapple));
  if(UV2.x>.5){
   c+=.05*pow(1.-abs(normalize(VERTEX).y),6.)*vec3(.85,.91,1.);
   c+=.014*(noise(p*37.)-.5);
  }
 }
 ALBEDO=c;
}
"""
 return matl
var quality=3
const QUALITY=["低","中","高","极高"]
const SIZES=[Vector2i(768,432),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900)]
var surface_mat
var tiers=[[],[],[]]
var pace=0.0
var counter=0
var frame_rate=0
var last_line=-1
var last_speed=-1
var built_track=-1

func quality_set(q):
 quality=clampi(q,0,3)
 crt.set_shader_parameter("ultra",float(quality==3))
 budget_mode=0
 time_over=0
 rolling_dt=.0167
 low.size=MOBILE_SIZES[quality] if mobile_mode else SIZES[quality]
 if not mobile_mode and quality==3 and DisplayServer.window_get_size().x<1440:
  budget_mode=1
  low.size=Vector2i(1280,720)
 low.msaa_3d=Viewport.MSAA_2X if quality>=2 and (not mobile_mode or quality==3) else Viewport.MSAA_DISABLED
 cam.far=[365,530,760,890][quality]

 if is_instance_valid(surface_mat):
  surface_mat.set_shader_parameter("detail_level",float(quality))
  surface_mat.set_shader_parameter("mobile_detail",1. if mobile_mode else 0.)
 for k in 3:
  for node in tiers[k]:
   node.visible=k<=quality
func scenery_init():
 tiers=[[],[],[]]
 surface_mat=road_mat()
func commit_zone():
 var obj=MeshInstance3D.new()
 obj.mesh=meshgen.commit()
 obj.material_override=surface_mat
 obj.extra_cull_margin=24
 world.add_child(obj)
 tiers[0].append(obj)
 meshgen.clear()
 meshgen.begin(Mesh.PRIMITIVE_TRIANGLES)
var steering_textures=[]
var cockpit_wheel_angle=0.0
var panels=[]
var clusters=[]
var boot_logos=[]
var gauge_digits=SystemFont.new()
var gauge_caption=SystemFont.new()
var num=SystemFont.new()
var bold=SystemFont.new()
var minimal=false
var time_over=0.
var budget_mode=0
var rolling_dt=.0167
var last_size=Vector2i.ZERO
const ICE=Color("c6d5e3")
const HOT=Color("ff553d")
const MINT=Color("51f3ce")
const SHADE=Color("050b12de")
func read_image(asset_path):
 if FileAccess.file_exists(asset_path):
  var image=Image.new()
  if image.load_png_from_buffer(FileAccess.get_file_as_bytes(asset_path))==OK:
   return image
 # Android export imports source PNGs as textures instead of retaining raw files.
 var imported=ResourceLoader.load(asset_path,"Texture2D")
 if imported is Texture2D:
  var image=imported.get_image()
  if image.is_compressed(): image.decompress()
  return image
 push_error("Missing image: "+asset_path)
 return Image.create(2,2,false,Image.FORMAT_RGBA8)

func setup_cabin():
 gauge_digits.font_names=["Bahnschrift SemiCondensed","Bahnschrift","Arial"]
 gauge_digits.font_weight=600
 gauge_digits.font_stretch=85
 gauge_caption.font_names=["Bahnschrift","Segoe UI","Arial"]
 gauge_caption.font_weight=500
 guide.layers=2
 for namefile in ["nd","g82","rs","r35","a90"]:
  var img=read_image("res://"+namefile+".png")
  panels.append(ImageTexture.create_from_image(img))
 for c in 5:
  var image=read_image("res://cluster%d.png"%c)
  clusters.append(ImageTexture.create_from_image(image))
  var logo=read_image("res://bootlogo%d.png"%c)
  boot_logos.append(ImageTexture.create_from_image(logo))
 for c in 5:
  var img=read_image("res://steer%d.png"%c)
  steering_textures.append(ImageTexture.create_from_image(img))
 num.font_names=["Bahnschrift","Arial"]
 num.font_weight=500
 bold.font_names=["Bahnschrift","Arial"]
 bold.font_weight=700
func cabin_frame(dt):
 var active=mode!="menu" and not studio_active
 if !active:
  return
 var angle=steer*[12.4,13.1,11.5,14.5,12.6][car]
 cockpit_wheel_angle=angle
func pace_control(dt):
 if mobile_mode:
  if studio_active or mode!="drive": return
  rolling_dt=lerpf(rolling_dt,min(.05,dt),.045)
  time_over=time_over+dt if rolling_dt>.0195 else maxf(0.,time_over-dt*.45)
  if time_over>1.25 and budget_mode<quality:
   budget_mode+=1
   low.size=MOBILE_SIZES[quality-budget_mode]
   low.msaa_3d=Viewport.MSAA_DISABLED
   time_over=0.
   rolling_dt=.0167
  return
 if studio_active or quality!=3: return
 var win=DisplayServer.window_get_size()
 if win!=last_size:
  last_size=win
  quality_set(quality)
 if mode!="drive" or (!ready_time and start_countdown<=0.): return
 rolling_dt=lerpf(rolling_dt,min(.05,dt),.047)
 if rolling_dt>.0171:
  time_over+=dt
 else:
  time_over=max(0.,time_over-dt*.5)
 if time_over>.75 and budget_mode<3:
  budget_mode+=1
  low.size=[Vector2i(1600,900),Vector2i(1280,720),Vector2i(1152,648),Vector2i(1088,612)][budget_mode]
  time_over=0
  rolling_dt=.0167
func numeral(x,y,s,px,c=Color.WHITE,center=false,heavy=false):
 var type=bold if heavy else num
 var strval=str(s)
 if center: x-=type.get_string_size(strval,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
 hud.draw_string(type,Vector2(round(x),round(y)),strval,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func stroke(a,b,c,w=1.):
 hud.draw_line(a,b,c,w,true)
func arc(x,y,r,a,b,c,w):
 hud.draw_arc(Vector2(x,y),r,a,b,80,c,w,true)
func dial(x,y,r,fr,limit,is_speed=false):
 var center=Vector2(x,y)
 hud.draw_circle(center,r,Color("0c1016"))
 var start=2.34
 var span=4.72
 arc(x,y,r,start,start+span,Color("8495a4"),1.5)
 if !is_speed: arc(x,y,r-2,start+span*.83,start+span,HOT,3)
 for k in range(limit*4+1):
  var t=float(k)/(limit*4)
  var d=Vector2.from_angle(start+span*t)
  var color=HOT if t>.83 and !is_speed else Color.WHITE
  stroke(center+d*(r-4),center+d*(r-(10 if k%4==0 else 6)),color,1.5 if k%4==0 else .8)
  if k%4==0 and (r>45 or k%8==0):
   var p=center+d*(r-15 if r<45 else r-18)
   numeral(p.x,p.y+4,k/4*(40 if is_speed else 1),12 if r>59 else 10,color,true)
 var needle=Vector2.from_angle(start+span*clamp(fr,0,1))
 stroke(center-needle*6,center+needle*(r-8),HOT,2.6)
 hud.draw_circle(center,5,Color("737984"))
 hud.draw_circle(center,3,Color("111621"))
func cluster_needle(b,normalized,ratio,radius,color=HOT,start=2.27,finish=6.23):
 var hub=b.position+b.size*normalized
 var angle=lerpf(start,finish,clampf(ratio,0.,1.))
 var vector=Vector2.from_angle(angle)
 stroke(hub-vector*4,hub+vector*radius,color,2.6)
 hud.draw_circle(hub,4.5,Color("262a2e"))
 hud.draw_circle(hub,2.,Color("101419"))
func cluster_value(b,normalized,value,size,color=Color.WHITE):
 var pt=b.position+b.size*normalized
 numeral(pt.x,pt.y,value,size,color,true,true)
func draw_cluster():
 # The artwork is OEM-inspired; the separate virtual gauge is authoritative.
 var boxes=[Rect2(333,465,450,171),Rect2(339,470,425,145),Rect2(338,462,435,162),Rect2(365,452,365,161),Rect2(386,465,347,143)]
 var b=boxes[car]
 hud.draw_texture_rect(clusters[car],b,false)
 var km=roundi(speed*3.6)
 var redline=[7200.,7200.,9000.,7100.,7000.][car]
 match car:
  0:
   cluster_needle(b,Vector2(.50,.50),rpm/8000.,68)
   cluster_needle(b,Vector2(.815,.60),speed*3.6/240.,47,HOT,2.2,6.67)
  1:
   cluster_value(b,Vector2(.485,.55),km,32)
   cluster_value(b,Vector2(.485,.78),gear,27)
  2:
   cluster_needle(b,Vector2(.50,.51),rpm/10000.,62,Color("f5cf45"),2.3,7.14)
   cluster_value(b,Vector2(.50,.74),km,19)
   cluster_value(b,Vector2(.584,.80),gear,17)
  3:
   cluster_needle(b,Vector2(.21,.565),speed*3.6/340.,44,HOT,2.20,6.85)
   cluster_needle(b,Vector2(.51,.532),rpm/8000.,58,HOT,2.27,6.22)
   cluster_needle(b,Vector2(.825,.43),gas,25,HOT,3.05,6.0)
   cluster_value(b,Vector2(.55,.72),gear,18)
   cluster_value(b,Vector2(.55,.81),km,17)
  4:
   cluster_needle(b,Vector2(.512,.54),rpm/redline,60,HOT,2.28,5.98)
   cluster_value(b,Vector2(.20,.54),km,24)
   cluster_value(b,Vector2(.512,.59),gear,24)
func poly(points,col):
 hud.draw_colored_polygon(PackedVector2Array(points),Color(col))
func cockpit():
 poly([Vector2(0,0),Vector2(74,0),Vector2(6,430),Vector2(0,540)],"191e24")
 poly([Vector2(0,0),Vector2(48,0),Vector2(0,315)],"0a0c11")
 poly([Vector2(0,0),Vector2(1280,0),Vector2(1280,20),Vector2(753,8),Vector2(140,18),Vector2(0,31)],"0b1016")
 var y=[146,112,134,100,100][car]
 var exposure=1.0
 if quality==3: exposure=.94+.07*sin(travel*.15)*sin(travel*.09)+.07*cos(yaw)
 hud.draw_set_transform(Vector2(0,-13))
 hud.draw_texture_rect(panels[car],Rect2(0,y,1280,765),false,Color(exposure,exposure,exposure))
 draw_cluster()
 draw_center_screen()
 var x=[558,551,551,546,558][car]
 hud.draw_set_transform(Vector2.ZERO)
 for s in [-1,1]:
  var pad=Vector2(x+165*s,573)
  rect(pad.x-10,pad.y-31,20,76,Color("363c41"))
  rect(pad.x-8,pad.y-30,16,69,Color("171c23"))
  numeral(pad.x,pad.y-9,"+" if s>0 else "−",15,ICE,true)
 var wheel_top=[380,380,380,373,386][car]
 var wheel_size=535.
 hud.draw_set_transform(Vector2(x,wheel_top+wheel_size*.5),cockpit_wheel_angle,Vector2.ONE)
 hud.draw_texture_rect(steering_textures[car],Rect2(-wheel_size*.5,-wheel_size*.5,wheel_size,wheel_size),false)
 hud.draw_set_transform(Vector2.ZERO)
func draw_lateral_g():
 var center=142.
 var magnitude=clampf(absf(lateral_g)/1.8,0.,1.)
 var tint=Color("65d5d8") if absf(lateral_g)<1.3 else LIME
 rect(24,631,236,65,Color("101922dc"))
 txt(35,653,"L",13,SOFT)
 txt(232,653,"R",13,SOFT)
 numeral(center,653,"%.2f G"%absf(lateral_g),20,Color.WHITE,true,true)
 rect(42,670,200,8,Color("4a5761"))
 var width=100.*magnitude
 rect(center-width if lateral_g<0. else center,670,width,8,tint)
 rect(center-1.,666,2,16,Color.WHITE)

func race_ui():
 if view==0: cockpit()
 virtual_gauge()
 draw_lateral_g()
 if shift_notice>0.:
  rect(1005,542,236,26,Color("18232ad9"))
  txt(1029,561,"转速过高，暂缓降挡",15,Color.WHITE)
 if sound_msg>0:
  rect(782,231,222,34,SHADE)
  txt(801,254,"声音已关闭" if muted else "声音已开启",17,MINT)
 if start_countdown>0.:
  rect(561,167,158,84,Color("111a24d9"))
  numeral(640,207,str(ceili(start_countdown)),44,Color.WHITE,true,true)
  txt(601,235,"准备发车",19,Color.WHITE)
 elif go_flash>0.:
  numeral(640,211,"GO",52,MINT,true,true)
 elif final_lap_notice>0.:
  rect(496,105,288,49,Color("101920ce"))
  hud.draw_line(Vector2(496,106),Vector2(784,106),LIME,2.)
  txt(591,138,"最后一圈",23,LIME)
 if minimal: return
 var side_shift=maxf(0.,150.-mobile_offset.x) if mobile_mode and not pad_active() else 0.
 rect(24+side_shift,29,260,100,SHADE)
 rect(24+side_shift,29,4,100,MINT)
 txt(42+side_shift,55,("侧滑练习" if practice==3 else ("首弯练习" if practice else "第 %d/%d 圈"%[mini(laps,times.size()+1),laps])),17,Color.WHITE)
 if practice: numeral(235+side_shift,55,"T1",15,MINT,true,true)
 if practice:
  numeral(42+side_shift,85,"F6   /   56" if practice==3 else "F2  50   /   F3  130",22,Color.WHITE,false,true)
  numeral(225+side_shift,85,"km/h",14,ICE)
  txt(42+side_shift,113,"距弯心  %d m"%max(0,(311-idx)*2) if idx<296 else ("向右入弯   →" if idx<314 else "←   准备左转"),16,MINT)
 else:
  numeral(40+side_shift,88,clock(timer),29,Color.WHITE,false,true)
  numeral(42+side_shift,114,"BEST    "+clock(prev),15,MINT)
  rect(24+side_shift,131,260,29,SHADE)
  numeral(42+side_shift,152,"TOTAL    "+clock(total),15)
 if invalid or (!practice and ghost.size()):
  rect(299+side_shift,29,140,36,SHADE)
  if invalid: txt(317+side_shift,54,"本圈无效",17,HOT)
  else: numeral(369+side_shift,55,"%+.3f"%delta_time,23,MINT if delta_time<=0 else HOT,true,true)
 mapdraw(985-side_shift,15,261,235)
 var status=QUALITY[quality]+"画质   "+str(frame_rate)+" FPS"
 var status_width=font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
 var status_at=Vector2(1249-side_shift-status_width,265)
 hud.draw_string_outline(font,status_at,status,HORIZONTAL_ALIGNMENT_LEFT,-1,13,3,Color(.035,.055,.08,.8))
 txt(status_at.x,status_at.y,status,13,Color(.88,.96,.99,.9))
 if level!=2 and ready_time and cue_dist>0 and speed>cue+3:
  var row=135 if practice else 165
  rect(24+side_shift,row,260,36,SHADE)
  txt(42+side_shift,row+24,("右弯" if direction(idx+cue_dist/2-3).angle_to(direction(idx+cue_dist/2+3))>0 else "左弯")+"    %d m    /    %d km/h"%[cue_dist,roundi(cue*3.6)],16,HOT if speed>limits[idx] else LIME)
 if !ready_time and start_countdown==0. and mode=="drive":
  rect(440,220,400,37,Color("071019aa"))
  txt(463,245,("手柄驾驶    按键可在设置中调整" if mobile_pad.device>=0 else "倾斜转向    触屏油门及刹车") if mobile_mode else ("%s 加速   %s 刹车   %s %s 转向"%[key_name(controls_keys.throttle),key_name(controls_keys.brake),key_name(controls_keys.left),key_name(controls_keys.right)]),17)


func radial_texture(colors,offsets,center,edge,width,height):
 var gradient=Gradient.new()
 gradient.colors=PackedColorArray(colors)
 gradient.offsets=PackedFloat32Array(offsets)
 var tex=GradientTexture2D.new()
 tex.gradient=gradient
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=center
 tex.fill_to=edge
 tex.width=width
 tex.height=height
 return tex
func setup_showroom():
 menu_background=radial_texture([Color("5a5c62"),Color("35383e"),Color("1d2026")],[0.,.49,1.],Vector2(.68,.44),Vector2(.02,.94),1280,720)
 menu_shadow=radial_texture([Color("000000ba"),Color("0000005c"),Color(0,0,0,0)],[0.,.48,1.],Vector2(.5,.5),Vector2(1.,.5),512,128)
func enter_showroom():
 if studio_active: return
 studio_active=true
 show_drag=false
 history_open=false
 settings_open=false
 world.visible=false
 guide.visible=false
 body.visible=false
 low.render_target_update_mode=SubViewport.UPDATE_DISABLED
 studio_car=-1
func update_showroom():
 if studio_car==car: return
 studio_car=car
 if not preview_cache.has(car):
  if mobile_mode: preview_cache.clear()
  var textures=[]
  for j in 8:
   var im=read_image("res://show%d_%d.png"%[car,j])
   textures.append(ImageTexture.create_from_image(im))
  preview_cache[car]=textures
func leave_showroom():
 if not studio_active: return
 studio_active=false
 show_drag=false
 body.visible=false
 studio_car=-1
 preview_cache.clear()
 world.visible=true
 cam.environment=race_environment
 low.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 quality_set(quality)
func draw_vehicle_preview():
 hud.draw_texture_rect(menu_background,Rect2(0,0,1280,720),false)
 for i in range(15):
  var y=520+i*12
  rect(365,y,915,12,Color(.35,.36,.38,.007*(15-i)))
 if not preview_cache.has(car): return
 var index=posmod(roundi(show_angle/(PI/4.)),8)
 var tex=preview_cache[car][index]
 var source=tex.get_size()
 var max_width=455. if index in [0,4] else 728.
 var scale_factor=[.91,1.,1.,1.,.95][car]
 var factor=minf(max_width*scale_factor/source.x,350./source.y)
 var baseline_size=source*factor
 var size=baseline_size*.70
 var location=Vector2(687-size.x*.5,510-baseline_size.y*.5-size.y*.5)
 hud.draw_texture_rect(menu_shadow,Rect2(687-size.x*.49,location.y+size.y-18,size.x*.98,44),false)
 hud.draw_texture_rect(tex,Rect2(location,size),false)
 for j in 8:
  hud.draw_circle(Vector2(687-49+j*14,location.y+size.y+32),3.7,LIME if index==j else Color("858b94"))
const MENU_CARS=["MX-5 ND","M4 G82","911 GT3 RS","GT-R R35","GR Supra A90"]
const START_BUTTON=Rect2(26,573,292,54)
const HISTORY_BUTTON=Rect2(26,638,140,39)
const SETTINGS_BUTTON=Rect2(177,638,141,39)
const MENU_PANEL=Rect2(20,90,316,459)
func menu_button(bounds,caption,primary=false):
 var hot=bounds.has_point(menu_hover)
 var style=StyleBoxFlat.new()
 style.bg_color=Color("ffe05e") if primary else Color("30353d") if hot else Color("23272e")
 if primary and hot: style.bg_color=Color("ffed89")
 style.set_corner_radius_all(5)
 hud.draw_style_box(style,bounds)
 var size=22 if primary else 17
 var width=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 txt(bounds.get_center().x-width*.5,bounds.get_center().y+size*.34,caption,size,Color("171b20") if primary else Color.WHITE)
func menu_choice(y,label,value,index):
 var row=Rect2(28,y,290,40)
 var hot=row.has_point(menu_hover)
 if selected==index or hot: rect(row.position.x,row.position.y,row.size.x,row.size.y,Color("282d34"))
 txt(39,y+26,label,18,Color("bfc5cf"))
 txt(145,y+27,"‹",26,Color.WHITE)
 var tw=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
 txt(223-tw*.5,y+26,value,20,Color.WHITE)
 txt(294,y+27,"›",26,Color.WHITE)
 hud.draw_line(Vector2(28,y+40),Vector2(318,y+40),Color("3b4047"),1.)
func draw_menu():
 draw_vehicle_preview()
 draw_vehicle_specs()
 draw_performance_radar()
 poly([Vector2(0,0),Vector2(405,0),Vector2(345,720),Vector2(0,720)],"16191f")
 poly([Vector2(0,0),Vector2(374,0),Vector2(330,720),Vector2(0,720)],"1c2026")
 numeral(30,60,"JUST RACE",36,Color.WHITE,false,true)
 rect(218,30,5,22,LIME)
 numeral(235,59,"1.1.6.3" if mobile_mode else "1.1.6",15,Color("b4bcc8"))
 rect(28,82,5,28,LIME)
 txt(44,107,"计时赛",28)
 for i in range(5):
  var y=125+i*38
  var row=Rect2(28,y,290,37)
  if i==car or row.has_point(menu_hover):
   rect(row.position.x,row.position.y,row.size.x,row.size.y,Color("31363e") if i==car else Color("272b32"))
  if i==car: rect(28,y,4,37,LIME)
  numeral(43,y+26,MENU_CARS[i],20,Color.WHITE,false,i==car)
  hud.draw_line(Vector2(28,y+37),Vector2(318,y+37),Color("3b4047"),1.)
 hud.draw_line(Vector2(28,329),Vector2(318,329),Color("767d87"),1.)
 menu_choice(337,"赛道",TRACKS[track].split(" ")[0],0)
 menu_choice(378,"难度",["简单","中等","困难"][level],2)
 menu_choice(419,"圈数",str(laps),3)
 menu_choice(460,"画质",QUALITY[quality],4)
 menu_choice(501,"变速箱","手动挡" if manual_transmission else "自动挡",5)
 txt(35,558,("上下选择  左右调整  A 确认  Y 设置" if mobile_pad.device>=0 else "倾斜手机转向 · 触屏操作") if mobile_mode else (("%s 降挡   /   %s 升挡"%[key_name(controls_keys.downshift),key_name(controls_keys.upshift)]) if manual_transmission else "↑↓  选择    ←→  调整"),14,Color("abb4be"))
 menu_button(START_BUTTON,"▶   开始驾驶",true)
 menu_button(HISTORY_BUTTON,"历史成绩")
 menu_button(SETTINGS_BUTTON,"设置")
 if pad_active() and not settings_open and not history_open:
  var target
  match selected:
   1: target=Rect2(28,125+car*38,290,37)
   6: target=START_BUTTON
   7: target=HISTORY_BUTTON
   8: target=SETTINGS_BUTTON
   _: target=Rect2(28,337+[0,2,3,4,5].find(selected)*41,290,40)
  hud.draw_rect(target.grow(1),Color.WHITE,false,2.)
 rect(385,590,7,49,LIME)
 numeral(409,608,CARS[car],28,Color.WHITE,false,true)
 numeral(410,637,ENGINE_DESC[car],19,Color("a9b3c2"))
 menu_button(Rect2(939,600,47,43),"‹")
 menu_button(Rect2(1200,600,47,43),"›")
 txt(1024,617,"拖动旋转",20)
 txt(1012,640,"8 角度浏览",13,Color("a9b3c2"))
 txt(409,681,("方向键选择和调整    A 开始驾驶    Y 设置    X 历史成绩" if mobile_pad.device>=0 else "横屏驾驶    倾斜转向    发车前保持手机中正") if mobile_mode else "F11 全屏    F2 / F3 / F6 练习    Enter 开始",15,Color("a9b3c2"))
func draw_settings():
 if mobile_mode and mobile_pad.opened:
  mobile_pad.draw(self)
  return
 rect(0,0,1280,720,Color("070a10b8"))
 rect(340,109,600,495,Color("23272f"))
 rect(340,109,600,2,LIME)
 txt(371,162,"设置",32)
 txt(371,198,"中等难度驾驶辅助",17,Color("b1bac7"))
 var labels=["转向灵敏度","弯前自动减速","牵引及稳定","ABS"]
 for i in 4:
  var y=224+i*62
  txt(374,y+29,labels[i],20,LIME if pad_active() and mobile_pad.assist_row==i else Color.WHITE)
  menu_button(Rect2(690,y,48,40),"−")
  numeral(785,y+28,"%d%%"%assist[i],21,Color.WHITE,true,true)
  menu_button(Rect2(833,y,48,40),"+")
  hud.draw_line(Vector2(374,y+49),Vector2(904,y+49),Color("414752"),1.)
 txt(374,495,"简单和困难模式自动使用各自预设。",16,SOFT)
 menu_button(Rect2(694,531,210,47),"完成",true)
 if mobile_mode: menu_button(mobile_pad.ENTRY,"手柄设置 / G8+")
 if pad_active():
  txt(374,561,"A 手柄设置    B 返回",18,LIME)
  return
 menu_button(LAYOUT_SETTINGS_BUTTON,"按键布局" if mobile_mode else "键位设置")
func menu_mouse(e):
 menu_hover=e.position
 if mode!="menu":
  show_drag=false
  if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and mode in ["pause","finish"]:
   if Rect2(372,544,176,49).has_point(e.position): mode="drive" if mode=="pause" else "menu"
   elif Rect2(558,544,176,49).has_point(e.position):
    if practice: drill(practice)
    else: begin()
   elif Rect2(744,544,176,49).has_point(e.position): mode="menu"
   elif mode=="pause" and LAYOUT_PAUSE_BUTTON.has_point(e.position):
    if mobile_mode: open_mobile_layout()
    else: open_keyboard_settings()
  return
 if e is InputEventMouseMotion:
  if show_drag and not history_open and not settings_open:
   show_angle-=e.relative.x*.009
  return
 if e.button_index!=MOUSE_BUTTON_LEFT: return
 if not e.pressed:
  show_drag=false
  return
 var at=e.position
 if history_open:
  if HISTORY_TAB.has_point(at): history_lap_view=!history_lap_view
  if Rect2(1017,620,198,49).has_point(at): history_open=false
  return
 if settings_open:
  if mobile_mode:
   if mobile_pad.opened:
    mobile_pad.click(at,cfg)
    return
   if mobile_pad.ENTRY.has_point(at):
    mobile_pad.opened=true
    return
  if LAYOUT_SETTINGS_BUTTON.has_point(at):
   if mobile_mode: open_mobile_layout()
   else: open_keyboard_settings()
   return
  if Rect2(694,531,210,47).has_point(at): settings_open=false
  for i in 4:
   var y=224+i*62
   if Rect2(690,y,48,40).has_point(at): assist[i]=clampi(assist[i]-5,0,100)
   if Rect2(833,y,48,40).has_point(at): assist[i]=clampi(assist[i]+5,0,100)
  return
 for i in 5:
  if Rect2(28,125+i*38,290,37).has_point(at):
   car=i
   selected=1
   return
 for i in 5:
  var row=Rect2(28,337+i*41,290,40)
  if row.has_point(at):
   selected=[0,2,3,4,5][i]
   change(-1 if at.x<224 else 1)
   return
 if START_BUTTON.has_point(at):
  begin()
  return
 if HISTORY_BUTTON.has_point(at):
  history_open=true
  return
 if SETTINGS_BUTTON.has_point(at):
  settings_open=true
  return
 if Rect2(939,600,47,43).has_point(at):
  show_angle+=PI/4
  return
 if Rect2(1200,600,47,43).has_point(at):
  show_angle-=PI/4
  return
 if Rect2(367,180,581,395).has_point(at): show_drag=true

func gauge_text(font_resource,at,value,size,color,center=false):
 var t=str(value)
 var p=at
 if center: p.x-=font_resource.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
 hud.draw_string(font_resource,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
func rpm_point(t):
 if t<=.45:
  var a=PI+PI*.5*t/.45
  return Vector2(1084,684)+Vector2(cos(a)*94.,sin(a)*96.)
 return Vector2(1084+154.*(t-.45)/.55,588.)
func virtual_gauge():
 var scale_factor=.83 if car==2 else 1.
 var origin=Vector2(1252,696)*(1.-scale_factor)
 if mobile_mode and not pad_active() and mobile_offset.x<150.:
  scale_factor=.84
  origin=Vector2(1090.+mobile_offset.x,696)-Vector2(1252,696)*scale_factor
 hud.draw_set_transform(origin,0.,Vector2.ONE*scale_factor)
 var face=PackedVector2Array([Vector2(977,690),Vector2(977,669),Vector2(981,645),Vector2(993,621),Vector2(1010,603),Vector2(1032,588),Vector2(1056,578),Vector2(1083,574),Vector2(1227,574),Vector2(1241,579),Vector2(1250,592),Vector2(1254,608),Vector2(1254,680),Vector2(1248,691),Vector2(1236,696),Vector2(985,696)])
 var shades=PackedColorArray()
 for pt in face:
  shades.append(Color(.92,.95,.97,.97).lerp(Color(.60,.68,.73,.97),clampf((pt.y-574.)/122.,0.,1.)))
 hud.draw_polygon(face,shades)
 face.append(face[0])
 hud.draw_polyline(face,Color("414b54"),2.,true)
 var fraction=clampf(rpm/[7200.,7200.,9000.,7100.,7000.][car],0.,1.)
 for j in 28:
  var a=rpm_point(float(j)/28.+.002)
  var b=rpm_point(float(j+1)/28.-.002)
  var side=(b-a).normalized().rotated(PI/2.)*5.4
  var shade=Color("159caf") if j<14 else Color("d6a133") if j<21 else Color("df513e")
  var bright=clampf(fraction*28.-j,0.,1.)
  poly([a+side,b+side,b-side,a-side],Color("64727e").lerp(shade,bright))
  if bright>0.: hud.draw_line(a-side,b-side,shade.lightened(.35),1.,true)
 gauge_text(gauge_caption,Vector2(1056,612),"RPM",10,Color("34404a"))
 gauge_text(gauge_digits,Vector2(1087,668),roundi(speed*3.6),56,Color("15222e"),true)
 gauge_text(gauge_caption,Vector2(1142,663),"km/h",13,Color("34404a"))
 hud.draw_line(Vector2(1181,618),Vector2(1181,673),Color("63717b"),1.,true)
 gauge_text(gauge_caption,Vector2(1215,630),"MT" if manual_transmission else "AT",11,Color("34404a"),true)
 gauge_text(gauge_digits,Vector2(1215,670),gear,44,Color("15222e"),true)
 gauge_text(gauge_caption,Vector2(1021,687),"B",9,Color("34404a"))
 rect(1035,682,89,2,Color("64727e"))
 rect(1035,682,89*brake,2,Color("c6382c"))
 gauge_text(gauge_caption,Vector2(1136,687),"T",9,Color("34404a"))
 rect(1150,682,86,2,Color("64727e"))
 rect(1150,682,86*gas,2,Color("117f90"))
 hud.draw_set_transform(Vector2.ZERO)
func draw_center_screen():
 var boxes=[Rect2(982,448,236,121),Rect2(870,491,332,113),Rect2(900,557,352,115),Rect2(883,486,229,130),Rect2(882,452,312,105)]
 var b=boxes[car]
 rect(b.position.x,b.position.y,b.size.x,b.size.y,Color("000000"))
 var logo_size=b.size.y*.94
 hud.draw_texture_rect(boot_logos[car],Rect2(b.get_center()-Vector2.ONE*logo_size*.5,Vector2.ONE*logo_size),false)
const TRACK_NAMES=["AUTODROMO NAZIONALE MONZA","SUZUKA CIRCUIT","CIRCUIT DE SPA-FRANCORCHAMPS","SILVERSTONE","RED BULL RING","INTERLAGOS"]
func sign_label(parent,value,at,pixel,back=false,color=Color.WHITE):
 var label=Label3D.new()
 label.text=value
 label.font=bold
 label.font_size=100
 label.pixel_size=pixel
 label.outline_size=0
 label.modulate=color
 label.position=at
 label.rotation.y=PI if back else 0.
 label.no_depth_test=false
 label.visibility_range_end=380.
 parent.add_child(label)
 return label
func sign_root(i,across):
 var root=Node3D.new()
 root.position=linepoint(i,across)
 world.add_child(root)
 var f=direction(i)
 root.look_at(root.position+xyz(f,0))
 return root
func logo_sign(parent,texture,at,size,back=false):
 var node=MeshInstance3D.new()
 node.mesh=QuadMesh.new()
 node.mesh.size=size
 var material=mat(Color.WHITE)
 material.albedo_texture=texture
 material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 node.material_override=material
 node.position=at
 node.rotation.y=PI if back else 0.
 parent.add_child(node)
func roadside_sign(i,side,texture):
 var root=sign_root(i,side*12.)
 box(root,Vector3(6.6,2.5,.19),Vector3(0,2.08,0),"eeeff0")
 var ratio=float(texture.get_width())/texture.get_height()
 var dims=Vector2(minf(6.3,2.2*ratio),minf(2.2,6.3/ratio))
 logo_sign(root,texture,Vector3(0,2.08,.11),dims)
 logo_sign(root,texture,Vector3(0,2.08,-.11),dims,true)
 for side_post in [-1,1]:
  box(root,Vector3(.15,1.1,.15),Vector3(side_post*2.2,.55,0),"7b8589")
func update_start_lamps():
 var stage=clampi(5-floori(start_countdown/.6),1,5) if start_countdown>0. else 0
 if stage==last_light_stage: return
 last_light_stage=stage
 for i in start_lamps.size():
  var lamp=start_lamps[i]
  lamp.material_override.albedo_color=Color("ff3826") if floori(float(i)/2.)<stage else Color("420c0b")
func empty_grandstand(i):
 var root=sign_root(i,-19.)
 for row in 7:
  var x=-row*.93
  var y=.36+row*.36
  box(root,Vector3(.94,y,46.),Vector3(x,y*.5,0),"a6a9a8" if row%2 else "b5b8b6")
  box(root,Vector3(.08,.06,46.),Vector3(x+.42,y+.025,0),"e0e1df")
 var count=7*60
 for back in [false,true]:
  var inst=MultiMeshInstance3D.new()
  var seats=MultiMesh.new()
  seats.transform_format=MultiMesh.TRANSFORM_3D
  seats.use_colors=true
  seats.mesh=BoxMesh.new()
  seats.mesh.size=Vector3(.13,.34,.55) if back else Vector3(.47,.10,.55)
  var surface=mat(Color.WHITE)
  surface.vertex_color_use_as_albedo=true
  if mobile_mode: surface.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
  inst.material_override=surface
  seats.instance_count=count
  for row in 7:
   for col in 60:
    var x=-row*.93
    var y=.36+row*.36
    var z=(col-29.5)*.7
    if col%15==0 or col%15==1:
     seats.set_instance_transform(row*60+col,Transform3D(Basis.IDENTITY,Vector3(0,-50,0)))
     continue
    seats.set_instance_transform(row*60+col,Transform3D(Basis.IDENTITY,Vector3(x-(.25 if back else 0.),y+(.29 if back else .08),z)))
    seats.set_instance_color(row*60+col,Color("7e2730") if floori(float(col)/10.)%2==0 else Color("c7cace"))
  inst.multimesh=seats
  root.add_child(inst)
 for k in range(-3,4):
  box(root,Vector3(.17,5.8,.18),Vector3(-6.65,2.9,k*7.),"56636c")
  var beam=box(root,Vector3(8.3,.16,.19),Vector3(-3.1,5.68,k*7.),"56636c")
  beam.rotation.z=.08
 var roof=box(root,Vector3(8.6,.20,47.),Vector3(-3.1,5.84,0),"c9ced1")
 roof.rotation.z=.08
 box(root,Vector3(.18,.32,47.),Vector3(1.1,5.99,0),"596772")
 if mobile_mode:
  var detail=Node3D.new()
  root.add_child(detail)
  tiers[2].append(detail)
  for k in range(-3,4):
   var support=box(detail,Vector3(.13,2.75,.13),Vector3(-5.6,4.65,k*7.),"56616b")
   support.rotation.z=.88
   for side in [-1,1]:
    box(detail,Vector3(.48,.14,.48),Vector3(-6.65,.08,k*7.+side*.16),"8c9498")
  for row in 7:
   for aisle in [-11.2,0.,11.2]:
    box(detail,Vector3(.89,.08,.74),Vector3(-row*.93,.40+row*.36,aisle),"d6d8d8")
  for k in range(-4,5):
   box(detail,Vector3(8.4,.045,.12),Vector3(-3.1,5.98,k*5.),"bac3cb")
func add_track_decor():
 start_lamps.clear()
 var image=read_image("res://tracklogo%d.png"%track)
 image.generate_mipmaps()
 var texture=ImageTexture.create_from_image(image)
 var root=sign_root(14,0.)
 for side in [-1,1]:
  for depth in [-.55,.55]:
   box(root,Vector3(.24,5.5,.24),Vector3(side*8.55,2.75,depth),"646e74")
   box(root,Vector3(.65,.28,.65),Vector3(side*8.55,.14,depth),"9ca0a2")
  for j in 5:
   var brace=box(root,Vector3(.12,1.3,.12),Vector3(side*8.55,j+0.75,0),"7c858a")
   brace.rotation.x=.63 if j%2==0 else -.63
 box(root,Vector3(17.4,.19,1.35),Vector3(0,5.42,0),"535e66")
 if mobile_mode:
  var detail=Node3D.new()
  root.add_child(detail)
  tiers[2].append(detail)
  for i in range(-8,9):
   box(detail,Vector3(.08,.83,.10),Vector3(i,5.08,-.53),"85919a")
   var beam=box(detail,Vector3(1.22,.085,.085),Vector3(i,5.08,-.52),"687681")
   beam.rotation.z=.55 if i%2==0 else -.55
  for side in [-1,1]:
   box(detail,Vector3(.51,.16,1.28),Vector3(side*8.55,4.98,0),"a5adb2")
 box(root,Vector3(16.5,1.7,.35),Vector3(0,6.22,0),"152332")
 box(root,Vector3(16.5,.09,.4),Vector3(0,5.40,0),"c7d5dd")
 var ratio=float(texture.get_width())/texture.get_height()
 for back in [false,true]:
  var dz=-.185 if back else .185
  logo_sign(root,texture,Vector3(-5.4 if not back else 5.4,6.22,dz),Vector2(minf(4.9,1.48*ratio),minf(1.48,4.9/ratio)),back)
  sign_label(root,TRACK_NAMES[track],Vector3(2.2 if not back else -2.2,6.37,dz),.0065 if track in [0,2] else .009,back)
  sign_label(root,"START / FINISH",Vector3(2.2 if not back else -2.2,5.83,dz),.005,back,Color("e5e8eb"))
 box(root,Vector3(3.65,.73,.42),Vector3(0,4.98,.04),"18212a")
 for column in 5:
  for row in 2:
   var light=MeshInstance3D.new()
   light.mesh=CylinderMesh.new()
   light.mesh.top_radius=.14
   light.mesh.bottom_radius=.14
   light.mesh.height=.065
   light.mesh.radial_segments=16
   light.rotation.x=PI/2.
   light.position=Vector3((column-2)*.66,5.15-row*.33,.30)
   light.material_override=mat(Color("420c0b"))
   root.add_child(light)
   start_lamps.append(light)
 for i in [18,int(n*.30),int(n*.65)]:
  var side=1 if i==18 else -1
  for attempt in 15:
   var place=linepoint(i,side*12.)
   var clear=true
   for j in range(0,n,8):
    if mini(abs(j-i),n-abs(j-i))<25: continue
    if Vector2(place.x,place.z).distance_squared_to(p(j))<110.: clear=false
   if clear:
    roadside_sign(i,side,texture)
    break
   i=(i+12)%n
 empty_grandstand(24)
# Factory reference specifications for the chosen generation and trim. The game uses
# its own approximate dynamics; the lower row and radar are from controlled internal tests.
const FACTORY_SPECS=[
 ["184 PS","205 N·m","约 1,053 kg","后驱"],
 ["510 PS","650 N·m","约 1,725 kg","后驱"],
 ["525 PS","465 N·m","约 1,450 kg","后驱"],
 ["570 PS","637 N·m","约 1,785 kg","四驱"],
 ["387 PS","500 N·m","约 1,542 kg","后驱"]
]
const ENGINE_DESC=["2.0 L  直列四缸 自然吸气","3.0 L  直列六缸 双涡轮增压","4.0 L  水平对置六缸 自然吸气","3.8 L  V6 双涡轮增压","3.0 L  直列六缸 涡轮增压"]
# Columns: 0–60, 0–100, 110-second max speed, 100–0 distance,
# initial yaw response at 130 km/h, and high-speed lateral grip proxy at 200 km/h.
const PERF_TESTS=[
 [3.5,6.14,207.7,37.8,0.324,1.085],
 [2.67,4.51,271.4,37.5,0.283,1.187],
 [1.7,2.93,277.8,28.9,0.397,1.815],
 [1.77,3.1,265.3,34.9,0.238,1.297],
 [2.43,4.17,256.2,35.4,0.349,1.246]
]
const RADAR_LABELS=["加速","极速","操控","制动","牵引","高速抓地"]
func performance_scores(c):
 var v=PERF_TESTS[c]
 return [2.93/v[1]*100.,v[2]/277.8*100.,v[4]/.397*100.,28.9/v[3]*100.,1.7/v[0]*100.,v[5]/1.815*100.]
func draw_spec_row(y,labels,values):
 for i in 4:
  var x=412+i*209
  txt(x,y,labels[i],14,Color("aeb8c3"))
  # These are short aligned value labels, with a subtle column divider.
  numeral(x,y+33,values[i],25,Color("eef1f4"),false,true)
  if i<3: hud.draw_line(Vector2(x+190,y-8),Vector2(x+190,y+35),Color("78828e45"),1.)
func draw_vehicle_specs():
 txt(412,32,"实车规格",18,Color("e3e8ee"))
 rect(405,14,3,22,LIME)
 draw_spec_row(53,["最大功率","峰值扭矩","整备质量","驱动方式"],FACTORY_SPECS[car])
 hud.draw_line(Vector2(399,101),Vector2(1246,101),Color("8b96a34f"),1.)
 txt(412,126,"游戏性能测试 · 自动挡",18,Color("e3e8ee"))
 rect(405,108,3,22,Color("a7d9d6"))
 var m=PERF_TESTS[car]
 draw_spec_row(149,["0–100 km/h","模拟极速","100–0 制动距离","0–60 km/h"],["%.2f s"%m[1],"%.0f km/h"%m[2],"%.1f m"%m[3],"%.2f s"%m[0]])
func radar_ring(center,radius,fraction):
 var points=PackedVector2Array()
 for i in 6:
  points.append(center+Vector2.from_angle(-PI/2.+TAU*i/6.)*radius*fraction)
 points.append(points[0])
 return points
func draw_performance_radar():
 var center=Vector2(1102,365)
 var radius=83.
 var style=StyleBoxFlat.new()
 style.bg_color=Color("141a22a9")
 style.border_color=Color("87929f30")
 style.set_border_width_all(1)
 style.set_corner_radius_all(12)
 hud.draw_style_box(style,Rect2(956,211,294,339))
 txt(977,243,"六维性能",21,Color.WHITE)
 numeral(1230,242,"100",13,Color("c1cbd4"),true)
 for scale_value in [.25,.50,.75,1.0]:
  hud.draw_polyline(radar_ring(center,radius,scale_value),Color("83919f46"),1.,true)
 for i in 6:
  var direction=Vector2.from_angle(-PI/2.+TAU*i/6.)
  hud.draw_line(center,center+direction*radius,Color("8b9aa34a"),1.,true)
 var scores=performance_scores(car)
 var shape=PackedVector2Array()
 for i in 6:
  var direction=Vector2.from_angle(-PI/2.+TAU*i/6.)
  shape.append(center+direction*radius*clampf(scores[i]/100.,0.,1.))
 hud.draw_colored_polygon(shape,Color("ffe05e32"))
 for pt in shape:
  hud.draw_circle(pt,3.8,Color("ffe05e"))
 shape.append(shape[0])
 hud.draw_polyline(shape,LIME,2.,true)
 var positions=[Vector2(1102,257),Vector2(1203,315),Vector2(1203,407),Vector2(1102,468),Vector2(1001,407),Vector2(1001,315)]
 for i in 6:
  var p=positions[i]
  var text_width=font.get_string_size(RADAR_LABELS[i],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
  txt(p.x-text_width*.5,p.y,RADAR_LABELS[i],13,Color("dce2e7"))
  numeral(p.x,p.y+18,roundi(scores[i]),14,LIME,true,true)
 hud.draw_line(Vector2(975,504),Vector2(1231,504),Color("87929f45"),1.)
 txt(977,527,"以本游戏五款车最佳值为 100",13,Color("aeb8c3"))
