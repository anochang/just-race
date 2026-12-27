extends RefCounted
const RATE=32000
var banks:Array[PackedFloat32Array]=[]
var current:=900.
var gain:=0.
var opening:=0.
var white:=RandomNumberGenerator.new()
var air:=0.
var high:=0.
var previous:=0.
var front_phase:=0.
var back_phase:=0.
var scrub:=0.
var tail:=0.
var jitter:=0.
var last_event:=0
var shift_age:=1.
var up:=true
var ptr:=0
var delay=PackedFloat32Array()
var revolutions:=0.
var filtered:=0.
var grass_blend:=0.0
var gravel_blend:=0.0
var curb_blend:=0.0
var terrain_pan:=0.0
var soil_low:=0.0
var soil_sub:=0.0
var rustle_high:=0.0
var rustle_low:=0.0
var impact_level:=0.0
var impact_low:=0.0
var curb_phase:=0.0
func surface_contact(g)->Vector4:
 if g.n<1: return Vector4.ZERO
 var forward:Vector2=g.direction(g.idx)
 var heading:float=wrapf(g.yaw-forward.angle(),-PI,PI)
 var wb:float=[2.31,2.86,2.46,2.78,2.47][g.car]
 var half_track:float=[.75,.80,.78,.80,.78][g.car]
 var bend:float=absf(g.direction(g.idx-3).angle_to(g.direction(g.idx+3)))
 var grass:=0.0
 var gravel:=0.0
 var curb:=0.0
 var pan:=0.0
 for axle in [-1.,1.]:
  for side in [-1.,1.]:
   var lateral:float=g.offset+axle*wb*.5*sin(heading)+side*half_track*cos(heading)
   var edge:=absf(lateral)
   var outside:=smoothstep(6.85,7.35,edge)
   var stone:=outside*(smoothstep(8.35,8.9,edge)*(1.-smoothstep(12.7,13.3,edge))) if bend>.095 else 0.0
   grass+=outside-stone
   gravel+=stone
   if bend>.036:
    curb+=smoothstep(6.6,6.82,edge)*(1.-smoothstep(7.35,7.62,edge))
   pan+=outside*side
 return Vector4(grass*.25,gravel*.25,curb*.25,clampf(pan*.5,-1.,1.))

func _init():
 white.seed=976211
 delay.resize(2048)
 var file=FileAccess.open("res://engines.pcm",FileAccess.READ)
 for k in 48:
  var n=file.get_32()
  var pcm=file.get_buffer(n*4).to_float32_array()
  pcm.append(pcm[0])
  banks.append(pcm)
 file.close()
func sync(event:int):
 last_event=event
 shift_age=1.
 gain=0.
 opening=0.
 current=0.
 previous=0.
 filtered=0.
 tail=0.
 scrub=0.
 delay.fill(0.)
 revolutions=0.
 grass_blend=0.
 gravel_blend=0.
 curb_blend=0.
 terrain_pan=0.
 soil_low=0.
 soil_sub=0.
 rustle_high=0.
 rustle_low=0.
 impact_level=0.
 impact_low=0.
 curb_phase=0.
func render(count:int,g)->PackedVector2Array:
 var out=PackedVector2Array()
 out.resize(count)
 if count==0: return out
 var enabled:bool=g.mode=="drive" and !g.muted
 if !enabled and gain<.0002: return out
 var active:=1. if enabled else 0.
 var model:int=g.family
 var inside:bool=g.view==0
 var target:float=g.rpm
 if current<1.: current=target
 var pedal:float=g.gas
 var speed:float=g.speed
 var contact:=surface_contact(g)
 var grass_target:=pow(clampf(contact.x,0.,1.),.72)
 var gravel_target:=pow(clampf(contact.y,0.,1.),.72)
 var curb_target:=contact.z
 var moving:=smoothstep(.9,10.,speed)*lerpf(.35,1.,smoothstep(6.,36.,speed))
 var rough_slip:=minf(1.,(g.sa_front+g.sa_rear)*.019+g.wheelspin*.25)
 var event_rate:=lerpf(12.,120.,smoothstep(2.,42.,speed))
 var terrain_active:=grass_target+gravel_target+curb_target+grass_blend+gravel_blend+curb_blend>.0003
 var fslip:float=smoothstep(3.8,13.0,g.sa_front)*minf(speed*.10,1.)
 var rslip:float=maxf(smoothstep(4.4,16.0,g.sa_rear),g.wheelspin*.78)*minf(speed*.14,1.)
 var wind:float=minf(1.,speed*speed*.00022)
 var road:float=minf(1.,speed*.03)*.047
 var target_open:float=pedal
 if g.shift_id!=last_event:
  shift_age=0.
  up=g.shift_up
  last_event=g.shift_id
 var body_cut:float=.34 if inside else .72
 var volume:float=.208 if inside else .234
 var spin_p:float=clampf(g.spin,-1.,1.)
 var redline:float=[7200.,7200.,9000.,7100.,7000.][g.car]
 var band:=-1
 var a:PackedFloat32Array
 var b:PackedFloat32Array
 var c:PackedFloat32Array
 var d:PackedFloat32Array
 var ia:=0.
 var ib:=0.
 var ic:=0.
 var id:=0.
 var na:=0
 var nb:=0
 var nc:=0
 var nd:=0
 var rpm_a:=0.
 var rpm_b:=0.
 for i in count:
  var noise:=white.randf_range(-1.,1.)
  var second:=white.randf_range(-1.,1.)
  air+=(noise-air)*.049
  high+=(second-high)*.19
  gain+=(active-gain)*.004
  jitter+=(noise-jitter)*.003
  current+=(target-current)*(.00032 if speed<3.2 else .0016)
  shift_age+=1./RATE
  var dip:=0.
  var blip:=0.
  if shift_age<.23:
   if up:
    dip=(1.-smoothstep(.025,.146,shift_age))*smoothstep(0.,.016,shift_age)
   else:
    blip=.29*smoothstep(.001,.028,shift_age)*(1.-smoothstep(.044,.123,shift_age))
  opening+=(maxf(target_open*(1.-dip*.40),blip)-opening)*.00096
  var n:=clampi(int(current*.001)-1,0,6)
  if n!=band:
   band=n
   var idx:=model*16+n*2
   a=banks[idx]
   b=banks[idx+1]
   c=banks[idx+2]
   d=banks[idx+3]
   na=a.size()-1
   nb=b.size()-1
   nc=c.size()-1
   nd=d.size()-1
   rpm_a=(band+1)*1000.
   rpm_b=rpm_a+1000.
   ia=fmod(revolutions/rpm_a,na)
   ib=fmod(revolutions/rpm_a,nb)
   ic=fmod(revolutions/rpm_b,nc)
   id=fmod(revolutions/rpm_b,nd)
  var x:=int(ia)
  var y:=int(ib)
  var z:=int(ic)
  var w:=int(id)
  var coast1:=lerpf(a[x],a[x+1],ia-x)
  var load1:=lerpf(b[y],b[y+1],ib-y)
  var coast2:=lerpf(c[z],c[z+1],ic-z)
  var load2:=lerpf(d[w],d[w+1],id-w)
  var inc:=current*(1.+jitter*.011)
  revolutions+=inc
  ia+=inc/rpm_a
  ib+=inc/rpm_a
  ic+=inc/rpm_b
  id+=inc/rpm_b
  if ia>=na: ia-=na
  if ib>=nb: ib-=nb
  if ic>=nc: ic-=nc
  if id>=nd: id-=nd
  var t:=smoothstep(rpm_a,rpm_b,current)
  if model==2 and n==6: t*=.33
  var wa:=sqrt(1.-t)
  var wb:=sqrt(t)
  var sample:float=(coast1*wa+coast2*wb)*sqrt(1.-opening)+(load1*wa+load2*wb)*sqrt(opening)
  filtered+=(sample-filtered)*(.11+.67*opening+.06*(current/redline))
  var motor:float=lerpf(filtered,sample,.22+.56*opening)*(.31+.50*opening+.20*current/redline)*(1.-.13*dip)
  # The actual torque cut and rev match supply the shift sound.
  previous+=body_cut*(motor-previous)
  scrub+=(fslip-scrub)*.002
  tail+=(rslip-tail)*.002
  front_phase+=TAU*(765.+speed*2.6+jitter*510.-scrub*74.)/RATE
  back_phase+=TAU*(577.+speed*3.4+air*142.-tail*57.)/RATE
  if front_phase>TAU: front_phase-=TAU
  if back_phase>TAU: back_phase-=TAU
  var tires:float=scrub*(sin(front_phase)*.19+sin(front_phase*2.)*.046+high*.35)+tail*(sin(back_phase)*.22+sin(2.*back_phase)*.055+air*.61)
  var off_mix:=0.0
  var terrain:=0.0
  if terrain_active:
   # Continuous terrain contact and stochastic substrate/vegetation response.
   grass_blend+=(grass_target-grass_blend)*(.00105 if grass_target>grass_blend else .00056)
   gravel_blend+=(gravel_target-gravel_blend)*(.00105 if gravel_target>gravel_blend else .00056)
   curb_blend+=(curb_target-curb_blend)*.0012
   terrain_pan+=(contact.w-terrain_pan)*.001
   off_mix=clampf(grass_blend+gravel_blend,0.,1.)
   soil_low+=(noise-soil_low)*.031
   soil_sub+=(noise-soil_sub)*.0047
   rustle_high+=(second-rustle_high)*.18
   rustle_low+=(second-rustle_low)*.035
   # Random impacts are spaced by distance traveled, rather than periodic clicks.
   if off_mix>.015 and noise>1.-2.*event_rate/RATE*off_mix*moving:
    impact_level=minf(1.,impact_level+.16+.34*absf(second)+.18*gravel_blend)
   impact_level*=.995-.007*gravel_blend
   impact_low+=(impact_level*noise-impact_low)*.065
   var low_roll:float=(soil_low-soil_sub)*1.44+soil_sub*.76
   var grass_rush:float=(rustle_high-rustle_low)*(.58+.20*rough_slip)
   var gravel_rattle:float=(high-rustle_low)*.51+impact_level*second*.63
   terrain=1.7*moving*(grass_blend*(low_roll*1.1+grass_rush+impact_low*.92)+gravel_blend*(low_roll*1.05+gravel_rattle+impact_low*.96))
   curb_phase=fmod(curb_phase+TAU*speed*2.1/RATE,TAU)
   terrain+=moving*curb_blend*(sin(curb_phase)*.07+low_roll*.38)
  tires*=1.-off_mix*.72
  var road_blend:=road*(1.-off_mix*.52)
  var ambience:float=air*(road_blend*3.1+wind*.33)+high*(road_blend+.06*wind)
  var dry:float=previous+tires+ambience+terrain
  var reflection:float=delay[(ptr-(357 if inside else 891))&2047]
  delay[ptr]=dry+reflection*.19
  ptr=(ptr+1)&2047
  var core:float=dry+.15*reflection
  var width:float=(reflection*.085+spin_p*tires*.23+second*wind*.025-terrain*terrain_pan*.31)
  out[i]=Vector2(tanh((core+width)*volume),tanh((core-width)*volume))*gain
 return out



