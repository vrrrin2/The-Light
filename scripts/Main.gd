extends Node2D

const W := 720.0
const H := 1280.0
const C_BG := Color("07111f")
const C_TEXT := Color("eaf8ff")
const C_MUTED := Color("8ba9bb")
const C_ACCENT := Color("52d5ff")
const C_BLUE := Color("168cff")

var page := "setup"
var previous_page := "home"
var profile := {"name":"", "age":0, "best":0, "affection":0.0, "sound":true, "music":true, "haptics":true}
var save_path := "user://the_light_save.json"
var ui := CanvasLayer.new()
var bg: TextureRect
var content := Control.new()
var fire_layer := Node2D.new()
var flame: Sprite2D
var aura: Sprite2D
var particles := GPUParticles2D.new()
var light_center := Vector2(360,410)
var target_pos := Vector2(360,410)
var velocity := Vector2.ZERO
var dragging := false
var holding := false
var hold_time := 0.0
var last_pointer := Vector2.ZERO
var idle_t := 0.0
var affection := 0.0
var score := 0
var energy := 65.0
var spawn_t := 0.0
var incoming: Array[Dictionary] = []
var back_count := 0
var back_deadline := 0.0
var double_tap_t := -10.0
var breathing := false
var breath_elapsed := 0.0
var breath_phase := 0
var breath_plan := [4.0,6.0]
var breath_label := "Breathe in"
var quiet_elapsed := 0.0
var autonomous_target := Vector2(360,540)
var autonomous_timer := 0.0
var response_lines := {
	"low":["Even a small light still changes a dark room.","Rest is not giving up. Sometimes it is how light gathers itself.","A seed sees only darkness before it sees the sky.","A lantern once worried that it was too small for the night. Then one traveler found the path because it stayed lit.","Clouds can hide the sky without removing it. Your brighter days can still be there."],
	"happy":["Keep this little moment. It belongs to you.","Joy does not need to be loud to be real.","Some days simply deserve to glow.","A tiny window caught the morning sun and filled an ordinary room with gold. Small joys can do that.","Let today be good without asking it to prove anything."],
	"energy":["Do not finish everything. Begin one small thing.","One step is enough to change your direction.","Your light does not need to be huge. It only needs to move.","A match does not light the whole road. It lights the next step, and that can be enough.","Start gently. Momentum can arrive after you begin."]
}

func _ready():
	get_viewport().size_changed.connect(_layout)
	load_profile()
	build_root()
	show_page("home" if profile.name != "" else "setup")
	_layout()

func build_root():
	add_child(ui)
	bg = TextureRect.new(); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.modulate=Color(0.62,0.72,0.86,0.42); ui.add_child(bg)
	var wash=ColorRect.new(); wash.color=Color(0.012,0.035,0.075,0.82); wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); wash.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(wash)
	ui.add_child(fire_layer)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.add_child(content)
	make_light()

func make_light():
	aura=Sprite2D.new(); aura.texture=load("res://assets/fx/aura.png"); aura.modulate=Color(0.1,0.65,1,0.16); aura.scale=Vector2(1.6,1.6); fire_layer.add_child(aura)
	flame=Sprite2D.new(); flame.texture=load("res://assets/light/idle.png"); flame.scale=Vector2(0.78,0.78); fire_layer.add_child(flame)
	particles.emitting=true; particles.amount=26; particles.lifetime=2.8; particles.randomness=0.7; particles.visibility_rect=Rect2(-240,-240,480,480)
	var pm=ParticleProcessMaterial.new(); pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius=70; pm.direction=Vector3(0,-1,0); pm.spread=35; pm.initial_velocity_min=8; pm.initial_velocity_max=25; pm.gravity=Vector3(0,-4,0); pm.scale_min=0.08; pm.scale_max=0.25; pm.color=Color(0.25,0.82,1,0.52); particles.process_material=pm
	var grad=Gradient.new(); grad.colors=PackedColorArray([Color(0.55,0.95,1,0.8),Color(0.15,0.48,1,0)]); var gt=GradientTexture1D.new(); gt.gradient=grad; particles.texture=gt
	fire_layer.add_child(particles)

func _layout():
	var s=get_viewport_rect().size
	if s.x<=0 or s.y<=0:return
	var scale_factor=min(s.x/W,s.y/H)
	fire_layer.scale=Vector2.ONE*scale_factor
	fire_layer.position=(s-Vector2(W,H)*scale_factor)*0.5

func clear_content():
	for n in content.get_children(): n.queue_free()
	incoming.clear()
	breathing=false

func set_bg(name:String):
	var p="res://assets/backgrounds/%s.jpg"%name
	bg.texture=load(p) if ResourceLoader.exists(p) else null

func label(text:String, size:int, pos:Vector2, color:=C_TEXT, align:=HORIZONTAL_ALIGNMENT_CENTER)->Label:
	var l=Label.new(); l.text=text; l.position=pos; l.size=Vector2(640,90); l.add_theme_font_size_override("font_size",size); l.add_theme_color_override("font_color",color); l.horizontal_alignment=align; l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; content.add_child(l); return l

func button(text:String,pos:Vector2,cb:Callable,w:=560.0,h:=84.0)->Button:
	var b=Button.new(); b.text=text; b.position=pos; b.size=Vector2(w,h); b.flat=true; b.add_theme_font_size_override("font_size",24); b.add_theme_color_override("font_color",C_TEXT); b.add_theme_color_override("font_hover_color",Color.WHITE); b.add_theme_color_override("font_pressed_color",C_ACCENT)
	var sb=StyleBoxFlat.new(); sb.bg_color=Color(0.06,0.16,0.25,0.42); sb.border_color=Color(0.3,0.78,1,0.20); sb.set_border_width_all(1); sb.corner_radius_top_left=26;sb.corner_radius_top_right=26;sb.corner_radius_bottom_left=26;sb.corner_radius_bottom_right=26; b.add_theme_stylebox_override("normal",sb); content.add_child(b); b.pressed.connect(cb); return b

func small_icon(path:String,pos:Vector2,cb:Callable)->TextureButton:
	var b=TextureButton.new(); b.texture_normal=load(path); b.ignore_texture_size=true; b.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED; b.position=pos; b.size=Vector2(58,58); b.modulate=Color(0.82,0.94,1,0.82); content.add_child(b); b.pressed.connect(cb); return b

func show_page(p:String):
	previous_page=page; page=p; clear_content(); back_count=0
	match p:
		"setup": setup_page()
		"home": home_page()
		"keep": keep_page()
		"mylight": mylight_page()
		"interact": interact_page()
		"breathe": breathe_page()
		"talk": talk_page()
		"quiet": quiet_page()
		"settings": settings_page()

func setup_page():
	set_bg("home"); light_center=Vector2(360,300)
	label("THE LIGHT",42,Vector2(40,80)); label("A little glow. A softer world.",18,Vector2(40,140),C_MUTED)
	label("What should your Light call you?",22,Vector2(40,500))
	var name=LineEdit.new(); name.placeholder_text="Name"; name.position=Vector2(100,600); name.size=Vector2(520,72); name.add_theme_font_size_override("font_size",22); content.add_child(name)
	var age=LineEdit.new(); age.placeholder_text="Age"; age.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER; age.position=Vector2(100,690); age.size=Vector2(520,72); age.add_theme_font_size_override("font_size",22); content.add_child(age)
	var msg=label("",16,Vector2(40,770),Color("ffb9b9"))
	button("MEET MY LIGHT",Vector2(80,860),func():
		var n=name.text.strip_edges(); var a=int(age.text)
		if n.length()<1 or a<1 or a>120: msg.text="Please enter your name and a valid age."; return
		profile.name=n; profile.age=a; save_profile(); show_page("home"))

func home_page():
	set_bg("home"); light_center=Vector2(360,330)
	label("THE LIGHT",34,Vector2(40,65)); label("Hello, %s."%profile.name,22,Vector2(40,525)); label("Your light is awake.",17,Vector2(40,575),C_MUTED)
	button("KEEP IT ALIVE\nPlay",Vector2(80,690),func():show_page("keep"))
	button("MY LIGHT\nConnect",Vector2(80,795),func():show_page("mylight"))
	button("QUIET TOGETHER\nRest",Vector2(80,900),func():show_page("quiet"))
	small_icon("res://assets/icons/settings.png",Vector2(620,1180),func():show_page("settings"))

func keep_page():
	set_bg("keep_alive"); light_center=Vector2(360,510); score=0; energy=65; spawn_t=0
	label("KEEP IT ALIVE",27,Vector2(40,55)); var s=label("0",36,Vector2(40,115)); s.name="ScoreLabel"; var e=label("Light 65%",15,Vector2(40,165),C_MUTED); e.name="EnergyLabel"
	label("Tap the side the fire wisp comes from",16,Vector2(40,1120),C_MUTED)
	small_icon("res://assets/icons/back.png",Vector2(25,45),func():show_page("home"))

func mylight_page():
	set_bg("my_light"); light_center=Vector2(360,350); label("MY LIGHT",30,Vector2(40,65)); label("Stay close. Explore gently.",17,Vector2(40,555),C_MUTED)
	button("INTERACT",Vector2(80,690),func():show_page("interact")); button("BREATHE",Vector2(80,795),func():show_page("breathe")); button("TALK",Vector2(80,900),func():show_page("talk")); small_icon("res://assets/icons/back.png",Vector2(25,45),func():show_page("home"))

func interact_page():
	set_bg("my_light"); light_center=Vector2(360,560); label("INTERACT",28,Vector2(40,55)); label("Touch • hold • stroke • drag • throw",16,Vector2(40,110),C_MUTED); label("There is nothing to win here.",16,Vector2(40,1110),C_MUTED); small_icon("res://assets/icons/back.png",Vector2(25,45),func():show_page("mylight"))

func breathe_page():
	set_bg("breathe"); light_center=Vector2(360,470); label("BREATHE",28,Vector2(40,55)); label("Let the Light set the pace.",16,Vector2(40,110),C_MUTED)
	button("RELAX   4 in / 6 out",Vector2(80,700),func():start_breath([4.0,6.0],"Relax")); button("BALANCE   4 / 4",Vector2(80,795),func():start_breath([4.0,4.0],"Balance")); button("BOX   4 / 4 / 4 / 4",Vector2(80,890),func():start_breath([4.0,4.0,4.0,4.0],"Box")); button("WIND DOWN   4 / 7",Vector2(80,975),func():start_breath([4.0,7.0],"Wind Down")); button("FOLLOW MY LIGHT",Vector2(80,1060),func():start_breath([5.0,1.0,7.0,1.0],"Follow My Light"),560,70); small_icon("res://assets/icons/back.png",Vector2(25,45),func():show_page("mylight"))

func start_breath(plan:Array,title:String):
	breath_plan=plan; breath_elapsed=0; breath_phase=0; breathing=true
	for n in content.get_children(): if n is Button: n.visible=false
	var l=label("Breathe in",26,Vector2(40,760),C_TEXT); l.name="BreathLabel"; label(title+" • tap Back anytime",15,Vector2(40,820),C_MUTED)

func talk_page():
	set_bg("talk"); light_center=Vector2(360,250); label("TALK",28,Vector2(40,52)); label("How are you feeling?",22,Vector2(40,465));
	button("I'm feeling low",Vector2(80,550),func():mood("low"),560,70); button("I'm happy",Vector2(80,635),func():mood("happy"),560,70); button("I need some energy",Vector2(80,720),func():mood("energy"),560,70)
	var input=LineEdit.new(); input.name="ChatInput"; input.placeholder_text="Talk to your Light... বাংলা / English"; input.position=Vector2(70,840); input.size=Vector2(580,70); input.add_theme_font_size_override("font_size",20); content.add_child(input)
	button("SEND",Vector2(460,930),func():free_reply(input.text),190,64); var reply=label("",19,Vector2(70,1010),C_TEXT); reply.name="Reply"; reply.size=Vector2(580,150); small_icon("res://assets/icons/back.png",Vector2(25,45),func():show_page("mylight"))

func mood(kind:String):
	var reply=content.get_node_or_null("Reply"); if reply: reply.text=response_lines[kind].pick_random()+"\n\nI'm here if you want to talk."
	set_light_state("listen")

func free_reply(t:String):
	if t.strip_edges()=="": return
	var reply=content.get_node_or_null("Reply")
	var bangla=RegEx.new(); bangla.compile("[\\u0980-\\u09FF]")
	if reply:
		reply.text = "আমি শুনছি। একটু ধীরে বললেও হবে। তোমার আলো এখানেই আছে।" if bangla.search(t) else "I'm listening. You don't need to rush. Your Light is right here."
	set_light_state("listen")

func quiet_page():
	set_bg("quiet_together"); light_center=Vector2(360,540); label("QUIET TOGETHER",22,Vector2(40,70),Color(0.8,0.92,1,0.65)); label("We don't have to do anything.",18,Vector2(40,1040),Color(0.7,0.86,0.95,0.55)); small_icon("res://assets/icons/back.png",Vector2(25,45),func():show_page("home"))

func settings_page():
	set_bg("deep_night"); light_center=Vector2(360,255); label("SETTINGS",28,Vector2(40,55));
	var snd=button("Sound: "+("On" if profile.sound else "Off"),Vector2(80,500),func(): profile.sound=!profile.sound; save_profile(); show_page("settings"),560,70)
	button("Music: "+("On" if profile.music else "Off"),Vector2(80,585),func(): profile.music=!profile.music; save_profile(); show_page("settings"),560,70)
	button("Haptics: "+("On" if profile.haptics else "Off"),Vector2(80,670),func(): profile.haptics=!profile.haptics; save_profile(); show_page("settings"),560,70)
	label("About The Light",24,Vector2(40,800)); label("The Light is a game about hope, love, and finding your way through darkness.\n\nMade by Yeamin Kabir Rintu\n\nDedicated to my lovely wife, Ashfia Khanam Joty - the light of my life.\n\nVersion 2.0",17,Vector2(70,860),C_MUTED); small_icon("res://assets/icons/back.png",Vector2(25,45),func():show_page("home"))

func _process(delta):
	idle_t+=delta
	if back_count>0 and Time.get_ticks_msec()/1000.0>back_deadline: back_count=0
	update_light(delta)
	if page=="keep": update_keep(delta)
	if breathing: update_breath(delta)
	if page in ["interact","quiet","home"] and not dragging: update_autonomy(delta)

func update_light(delta):
	var idle_offset=Vector2(sin(idle_t*0.72)*8.0, sin(idle_t*1.05)*12.0)
	var desired=target_pos if dragging else light_center+idle_offset
	var stiffness=18.0 if dragging else 5.0; velocity += (desired-flame.position)*stiffness*delta; velocity*=pow(0.045,delta); flame.position += velocity*delta; aura.position=flame.position; particles.position=flame.position
	var breathe=1.0+sin(idle_t*1.7)*0.025
	var speed=velocity.length(); var stretch=clamp(speed/900.0,0.0,0.17)
	flame.scale=Vector2(0.78*(breathe+stretch),0.78*(breathe-stretch*0.45)); flame.rotation=lerp_angle(flame.rotation,clamp(velocity.x/1800.0,-0.20,0.20),1.0-pow(0.02,delta)); aura.scale=Vector2.ONE*(1.55+sin(idle_t*1.2)*0.06+affection*0.05); aura.modulate.a=0.13+0.04*sin(idle_t*1.3)+affection*0.03
	if holding: hold_time+=delta; affection=min(1.0,affection+delta*0.02); if hold_time>0.42: set_light_state("held")

func update_autonomy(delta):
	autonomous_timer-=delta
	if autonomous_timer<=0:
		autonomous_timer=randf_range(2.8,6.5)
		autonomous_target=light_center+Vector2(randf_range(-85,85),randf_range(-55,65))
	light_center=light_center.lerp(autonomous_target,1.0-pow(0.22,delta))
	if page=="quiet":
		quiet_elapsed+=delta
		if quiet_elapsed>18.0:
			quiet_elapsed=0.0
			var phrases=["I'm here.","Take your time.","We don't have to do anything.","Just stay for a while."]
			var q=label(phrases.pick_random(),16,Vector2(40,960),Color(0.7,0.88,1,0.52)); var tw=create_tween(); tw.tween_property(q,"modulate:a",0.0,2.5).set_delay(4.0); tw.tween_callback(q.queue_free)

func set_light_state(s:String):
	var p="res://assets/light/%s.png"%s
	if ResourceLoader.exists(p) and flame.texture != load(p): flame.texture=load(p)

func update_keep(delta):
	spawn_t-=delta
	if spawn_t<=0:
		spawn_t=max(0.48,1.8-score*0.012); spawn_wisp(-1 if randf()<0.5 else 1)
	energy=max(0,energy-delta*1.7)
	var el=content.get_node_or_null("EnergyLabel"); if el:el.text="Light %d%%"%int(energy)
	if energy<=0: finish_keep()
	for d in incoming.duplicate():
		if not is_instance_valid(d.node): incoming.erase(d); continue
		d.node.position.x += d.dir*190.0*delta; d.node.position.y += sin((idle_t+d.phase)*3.0)*18.0*delta
		if (d.dir>0 and d.node.position.x>600) or (d.dir<0 and d.node.position.x<120): d.node.queue_free(); incoming.erase(d); energy=max(0,energy-8)

func spawn_wisp(side:int):
	var s=Sprite2D.new(); s.texture=load("res://assets/fx/sparkle.png"); s.modulate=Color(0.15,0.8,1,0.84); s.scale=Vector2(0.20,0.20); s.position=Vector2(80 if side==1 else 640,510+randf_range(-80,80)); fire_layer.add_child(s); incoming.append({"node":s,"dir":side,"side":side,"phase":randf()*3.0})

func tap_keep(pos:Vector2):
	var wanted=-1 if pos.x<W/2 else 1; var chosen:Dictionary={}; var dist=9999.0
	for d in incoming:
		if d.side==wanted and is_instance_valid(d.node): var dd=abs(d.node.position.x-light_center.x); if dd<dist:dist=dd;chosen=d
	if chosen.is_empty(): energy=max(0,energy-4); return
	chosen.node.queue_free(); incoming.erase(chosen); score+=1; energy=min(100,energy+5.5); var sl=content.get_node_or_null("ScoreLabel"); if sl:sl.text=str(score); pulse(); haptic(18)

func finish_keep():
	profile.best=max(int(profile.best),score); save_profile(); incoming.clear(); breathing=false; clear_content(); label("The light is resting.",25,Vector2(40,500)); label("Score %d     Best %d"%[score,int(profile.best)],20,Vector2(40,590),C_MUTED); button("BEGIN AGAIN",Vector2(80,730),func():show_page("keep")); button("HOME",Vector2(80,830),func():show_page("home"))

func pulse():
	var tw=create_tween(); tw.tween_property(flame,"scale",flame.scale*1.12,0.09).set_trans(Tween.TRANS_SINE); tw.tween_property(flame,"scale",Vector2(0.78,0.78),0.22).set_trans(Tween.TRANS_SINE)

func haptic(ms:int):
	if profile.haptics and OS.has_feature("mobile"): Input.vibrate_handheld(ms)

func update_breath(delta):
	breath_elapsed+=delta; var dur=float(breath_plan[breath_phase]); var t=clamp(breath_elapsed/dur,0,1); var lbl=content.get_node_or_null("BreathLabel")
	var four=breath_plan.size()==4; var inhale=breath_phase==0; var exhale=(breath_phase==1 and not four) or (breath_phase==2 and four)
	if lbl: lbl.text="Breathe in" if inhale else ("Breathe out" if exhale else "Hold")
	var target=1.16 if inhale else (0.88 if exhale else flame.scale.x/0.78); var eased=t*t*(3-2*t); var base=lerp(0.90,1.16,eased) if inhale else (lerp(1.16,0.90,eased) if exhale else target)
	flame.scale=Vector2.ONE*0.78*base; aura.scale=Vector2.ONE*(1.5+0.35*(base-0.9)/0.26)
	if breath_elapsed>=dur: breath_elapsed=0; breath_phase=(breath_phase+1)%breath_plan.size(); haptic(12)

func _unhandled_input(event):
	var p:=Vector2.ZERO; var pressed=false; var released=false; var motion=false
	if event is InputEventScreenTouch: p=event.position; pressed=event.pressed; released=!event.pressed
	elif event is InputEventScreenDrag: p=event.position; motion=true
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT: p=event.position; pressed=event.pressed; released=!event.pressed
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): p=event.position; motion=true
	else: return
	var local=(p-fire_layer.position)/fire_layer.scale.x
	if pressed:
		var now=Time.get_ticks_msec()/1000.0; if now-double_tap_t<0.34: toggle_fullscreen(); double_tap_t=-10.0
		else: double_tap_t=now
		if page=="keep": tap_keep(local); return
		if page in ["home","mylight","interact","breathe","talk","quiet"] and local.distance_to(flame.position)<190: dragging=true;holding=true;hold_time=0;last_pointer=local;target_pos=local;set_light_state("curious");haptic(8)
	elif motion and dragging:
		velocity+=(local-last_pointer)*12.0; last_pointer=local; target_pos=local; set_light_state("drag_left" if velocity.x<0 else "drag_right")
	elif released and dragging:
		dragging=false;holding=false;hold_time=0;velocity+=(local-last_pointer)*18.0;set_light_state("release");affection=min(1.0,affection+0.01);profile.affection=affection;save_profile()

func toggle_fullscreen():
	if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST: handle_back()

func handle_back():
	if page!="home": show_page("home"); return
	var now=Time.get_ticks_msec()/1000.0
	if now>back_deadline: back_count=0
	back_count+=1; back_deadline=now+3.0
	if back_count>=3: exit_prompt()
	else:
		var toast=label("Press Back %d more time%s to leave"%[3-back_count,"" if 3-back_count==1 else "s"],14,Vector2(40,1160),Color(0.7,0.86,0.95,0.65)); create_tween().tween_property(toast,"modulate:a",0.0,1.5).set_delay(0.6)

func exit_prompt():
	back_count=0; var panel=ColorRect.new(); panel.color=Color(0.015,0.045,0.085,0.96); panel.position=Vector2(50,430); panel.size=Vector2(620,350); content.add_child(panel); label("Leave your Light?",27,Vector2(40,465)); label("Your Light will be here when you return.",16,Vector2(40,530),C_MUTED); button("STAY",Vector2(90,630),func():panel.queue_free();show_page("home"),250,66); button("LEAVE",Vector2(380,630),func():
		if OS.has_feature("web"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED); show_page("home")
		else: get_tree().quit(),250,66)

func load_profile():
	if not FileAccess.file_exists(save_path): return
	var f=FileAccess.open(save_path,FileAccess.READ); var d=JSON.parse_string(f.get_as_text()); if d is Dictionary:
		for k in profile.keys(): if d.has(k): profile[k]=d[k]
	affection=float(profile.affection)

func save_profile():
	var f=FileAccess.open(save_path,FileAccess.WRITE); f.store_string(JSON.stringify(profile))
