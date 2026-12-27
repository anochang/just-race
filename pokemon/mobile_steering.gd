extends RefCounted

# Android reports gravity and gyroscope in screen-oriented coordinates.
# Integrate the gyro for response; let gravity correct long-term drift.
const FULL_LOCK=deg_to_rad(30.)
const DEAD_ZONE=deg_to_rad(2.)
var calibrated=false
var gravity_reference=false
var neutral=0.
var roll=0.
var output=0.

func reset():
 calibrated=false
 gravity_reference=false
 neutral=0.
 roll=0.
 output=0.

func update(gravity:Vector3,acceleration:Vector3,gyroscope:Vector3,delta:float)->float:
 var source=gravity if gravity.length()>3. else acceleration
 var plane=Vector2(source.x,source.y).length()
 var dt=clampf(delta,0.,.05)
 if not calibrated:
  if source.length()<3. and gyroscope.length()<.01: return 0.
  calibrated=true
  gravity_reference=plane>=2.4
  if gravity_reference: neutral=atan2(-source.x,source.y)
  return 0.
 roll=wrapf(roll-gyroscope.z*dt,-PI,PI)
 if plane>=2.4:
  var raw_angle=atan2(-source.x,source.y)
  if not gravity_reference:
   neutral=wrapf(raw_angle-roll,-PI,PI)
   gravity_reference=true
  var measured=wrapf(raw_angle-neutral,-PI,PI)
  var follow=1.-exp(-dt*(5.0 if gravity.length()>3. else 2.4))
  roll=lerp_angle(roll,measured,follow)
 else:
  # Correct drift gently when the phone is held almost flat.
  roll=lerp_angle(roll,0.,1.-exp(-dt*.06))
 var amount=clampf((absf(roll)-DEAD_ZONE)/(FULL_LOCK-DEAD_ZONE),0.,1.)
 var target=signf(roll)*pow(amount,1.12)
 output=lerpf(output,target,1.-exp(-dt*24.))
 return output
