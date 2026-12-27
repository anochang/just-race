extends SceneTree
func _init():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 g.mobile_mode=true
 root.add_child(g)
 await process_frame
 g.mode="drive"
 g.manual_transmission=false
 var fails=0
 var slowest=999.
 for t in 6:
  g.track=t
  g.load_track()
  var steep=0
  var grade=-100.
  for j in g.n:
   var rise=g.heights[(j+2)%g.n]-g.heights[posmod(j-2,g.n)]
   if rise>grade:
    grade=rise
    steep=j
  for c in 5:
   g.car=c
   g.load_track()
   for difficulty in 3:
    g.level=difficulty
    for turn in [0.,1.,-1.]:
     g.reset()
     g.idx=steep
     g.gear=4
     g.speed=36.
     g.offset=11.
     g.pitch=.14
     g.recover()
     for i in 240: g.step(turn,1.,0.)
     slowest=minf(slowest,g.speed)
     if g.speed<.1:
      fails+=1
      if fails<=6: print("stuck: ",[t,c,difficulty,turn,g.rpm])
 print("270 AT launches: stuck=",fails," min km/h=",slowest*3.6)
 quit(int(fails>0))
