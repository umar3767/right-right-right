extends "../server/main.gd"

# The real server loop on loopback, with repeatable road seeds and one finite
# finish fixture so the two clients can exercise the normal results/rematch UI.
class SeededRooms extends "../server/rooms.gd":
	var random := RandomNumberGenerator.new()

	func _init():
		random.seed=4001

	func number():
		return random.randi()

var observed_game
var run_number := 0
var observed_motion := false
var observed_wait := false
var fixture_finished := false
var finish_signal := OS.get_environment("RRR_NET_FINISH_SIGNAL")

func _initialize():
	hub=SeededRooms.new()
	OS.set_environment("ROAD_PROXY","1")
	super._initialize()

func _physics_process(dt):
	super._physics_process(dt)
	for room in hub.rooms.values():
		if room.mode!="run":
			continue
		var game=room.game
		if game!=observed_game:
			observed_game=game
			observed_motion=false
			run_number+=1
			print("NET seed ",run_number," ",game.state.seed)
		if not observed_motion and game.state.throttle>0 and game.state.v>0:
			observed_motion=true
			var now=Time.get_ticks_usec()
			print("NET trace ",run_number," simulation ",roundi(Time.get_unix_time_from_system()*1000000)," ",now)
		if run_number!=1 or fixture_finished:
			continue
		if hub.frozen(room):
			observed_wait=true
		elif observed_wait and not finish_signal.is_empty() and FileAccess.file_exists(finish_signal):
			fixture_finished=true
			game.impact(20.0)
			print("NET fixture authoritative collision")
	return false
