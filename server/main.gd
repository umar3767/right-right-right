extends SceneTree
const Rooms = preload("rooms.gd")
var hub=Rooms.new()
var tcp=TCPServer.new()
var peers={}
var serial=0
var ticks=0

func _initialize():
	Engine.max_fps=60
	var port=int(OS.get_environment("GAME_PORT")) if OS.has_environment("GAME_PORT") else 9080
	hub.behind_proxy=OS.get_environment("ROAD_PROXY")=="1"
	if tcp.listen(port,"127.0.0.1" if hub.behind_proxy else "*")!=OK:
		quit(1)
	else:
		print("Listening ",port)

func _physics_process(dt):
	hub.advance(dt)
	ticks+=1
	for slot in 8:
		if not tcp.is_connection_available(): break
		var stream=tcp.take_connection()
		if peers.size()>=512:
			stream.disconnect_from_host()
		else:
			stream.set_no_delay(true)
			var ws=WebSocketPeer.new()
			ws.inbound_buffer_size=8192
			ws.max_queued_packets=32
			ws.heartbeat_interval=3
			if ws.accept_stream(stream)==OK:
				serial+=1
				peers[serial]={ws=ws,ip=stream.get_connected_host(),start=hub.now,n=0,joined=false,last=hub.now,closing=0}
	for id in peers.keys():
		var client=peers[id]
		var ws=client.ws
		ws.poll()
		if ticks%60==0:
			client.n=0
		if ws.get_ready_state()==WebSocketPeer.STATE_CLOSED or (not client.joined and hub.now-client.start>8) or hub.now-client.last>10 or (client.closing and hub.now-client.closing>1):
			hub.drop(id)
			peers.erase(id)
			continue
		if ws.get_ready_state()!=WebSocketPeer.STATE_OPEN:
			continue
		if client.closing:
			if hub.now>=client.closing:
				ws.close(1008)
			continue
		while ws.get_available_packet_count():
			var data=ws.get_packet()
			client.n+=1
			if client.n>48 or data.size()>768 or not ws.was_string_packet():
				client.closing=hub.now
				ws.close(1008)
				break
			var parser=JSON.new()
			if parser.parse(data.get_string_from_utf8())!=OK or not parser.data is Dictionary:
				client.closing=hub.now
				ws.close(1008)
				break
			var m=parser.data
			client.last=hub.now
			if not client.joined:
				var err=hub.enter(id,client.ip,m)
				if err!="":
					ws.send_text(JSON.stringify({error=err}))
					# Let the client read the rejection before WebSocketPeer
					# discards its incoming queue on close. Ignore all new input.
					client.closing=hub.now+0.35
					break
				client.joined=true
				var p=hub.users[id]
				ws.send_text(JSON.stringify({session=p.session,token=p.resume,code=p.code}))
			else:
				hub.command(id,m)
		if client.joined and ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
			if not hub.users.has(id):
				ws.send_text('{"error":"closed"}')
				client.closing=hub.now+0.35
				ws.close()
			elif ticks%3==0 and ws.get_current_outbound_buffered_amount()<4096:
				ws.send_text(JSON.stringify(hub.snapshot(id)))
	return false
