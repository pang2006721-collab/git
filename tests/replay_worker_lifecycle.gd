extends SceneTree
class Level extends Node2D:
    signal died
    var dead := false
    var exit_in_progress := false
    var player: Node
class SlowFrame extends RefCounted:
    var jpeg := PackedByteArray()
    func encode():
        OS.delay_msec(30)
        var image=Image.create(8,8,false,Image.FORMAT_RGB8)
        image.fill(Color.GREEN)
        jpeg=image.save_jpg_to_buffer(.76)
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, message: String):
    if not ok:
        failures+=1
        push_error(message)
func submit(history):
    history._encode_job=SlowFrame.new()
    history._encode_stage=&"hell"
    history._encode_generation=history._generation
    history._encode_task=WorkerThreadPool.add_task(history._encode_job.encode)
func finish(history):
    while history._encode_task!=-1:
        await process_frame
func run():
    var level=Level.new()
    root.add_child(level)
    level.player=Node.new()
    level.player.name="Demon"
    level.add_child(level.player)
    var history=load("res://modules/cinematic/run_retrospective.gd").new()
    history.recording_enabled=false
    level.add_child(history)
    submit(history)
    history._collect_encoded_frame()
    check(history.recent[&"hell"].is_empty(),"Pending compression does not publish an incomplete frame")
    await finish(history)
    check(history.recent[&"hell"].size()==1,"Background completion publishes a valid frame")
    var image=Image.new()
    check(image.load_jpg_from_buffer(history.recent[&"hell"][0])==OK,"Worker JPEG is readable")
    submit(history)
    level.dead=true
    level.died.emit()
    level.dead=false
    await finish(history)
    check(history.recent[&"hell"].size()==1,"A previous life cannot append late frames after retry")
    check(history.deaths[&"hell"]==1 and history.failures[&"hell"].size()==1,"Death statistics and the existing failure clip survive")
    submit(history)
    history.frozen=true
    await finish(history)
    check(history.recent[&"hell"].size()==1,"Settlement freeze rejects late frames")
    history.frozen=false
    submit(history)
    history.free()
    await process_frame
    print("REPLAY_WORKER_LIFECYCLE failures=",failures)
    quit(failures)
