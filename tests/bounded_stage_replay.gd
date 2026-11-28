extends SceneTree
class Level extends Node2D:
    signal died
    var dead:=false
    var exit_in_progress:=false
    var player:Node
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
    if not ok:
        failures+=1
        push_error(message)
func run():
    var level=Level.new()
    root.add_child(level)
    current_scene=level
    var history=load("res://modules/cinematic/run_retrospective.gd").new()
    level.add_child(history)
    history.set_process(false)
    check(history.advance_recording_window(&"hell",9.9)==0,"No capture in the first ten active seconds")
    check(is_equal_approx(history.advance_recording_window(&"hell",.2),.1),"Crossing the delay only counts time inside the window")
    check(is_equal_approx(history.advance_recording_window(&"hell",20),5.9),"Recording window ends after six seconds")
    check(history.advance_recording_window(&"hell",100)==0,"Completed stage never restarts its recording")
    check(history.stage_seconds[&"ocean"]==0,"Each stage has an independent clock")
    for stage in history.stage_seconds:history.stage_seconds[stage]=0.0
    if DisplayServer.get_name()!="headless":
        history.capture_delay_seconds=.5
        history.clip_seconds=.6
        var paint=ColorRect.new()
        paint.color=Color.RED
        paint.size=Vector2(1920,1080)
        level.add_child(paint)
        var body=Node.new()
        body.name="Soul"
        level.add_child(body)
        level.player=body
        history.set_process(true)
        await create_timer(.2).timeout
        check(history.stage_seconds[&"hell"]==0,"Transition soul does not start the timer")
        for actor in ["Demon","Fish","Squirrel","Bird"]:
            body.name=actor
            var stage:StringName=history.stage_for_player(body)
            await create_timer(.2).timeout
            check(history.recent[stage].is_empty(),"Each stage waits before starting GPU capture")
            await create_timer(1.1).timeout
            check(history.recent[stage].size()>=2,"Each stage records an actual playable clip")
            var count:int=history.recent[stage].size()
            var encoded:PackedByteArray=history.recent[stage][0] if count>0 else PackedByteArray()
            var image=Image.new()
            check(image.load_jpg_from_buffer(encoded)==OK,"Bounded clip is valid JPEG")
            await create_timer(.25).timeout
            check(history.recent[stage].size()==count and history._encode_task==-1 and not history._capturing,"No GPU capture or compression continues after the window")
            level.dead=true
            level.died.emit()
            await create_timer(.1).timeout
            level.dead=false
            await create_timer(.2).timeout
            check(history.recent[stage].size()==count and history.stage_seconds[stage]==1.1,"Retry retains clip and never reopens recording")
            check(history.snapshot().clips[stage].size()==count,"Settlement receives one clip without duplicated failure footage")
    print("BOUNDED_STAGE_REPLAY_FAILURES=",failures)
    quit(failures)
