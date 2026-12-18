extends Control
# Static title illustration. Randomness here never supplies scenario seeds.
var rng := RandomNumberGenerator.new()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func wash(y: float, h: float, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(0,y), Vector2(1280,y), Vector2(1280,y+h), Vector2(0,y+h)]),
		PackedColorArray([a,a,b,b]))

func ridge(points: Array, tint: Color, rough: float) -> void:
	var top := PackedVector2Array()
	var offset := 0.0
	for i in range(0, points.size()-2, 2):
		for x in range(points[i], points[i+2], 3):
			offset = offset * 0.81 + rng.randf_range(-rough, rough)
			var y := lerpf(points[i+1], points[i+3], inverse_lerp(points[i], points[i+2], x))
			top.append(Vector2(x, y+offset))
	var poly := top.duplicate()
	poly.append(Vector2(1280,800))
	poly.append(Vector2(0,800))
	draw_colored_polygon(poly,tint)
	for i in range(0,top.size()-8,4):
		var p := top[i]
		var q := top[i+4]
		if q.y > p.y:
			draw_colored_polygon([p,q,p+Vector2(-rng.randf_range(5,55),rng.randf_range(24,86))], Color("ffe6a010"))

func spire(base: Vector2, h: float) -> void:
	var c := Color("0a2229")
	var tip := base + Vector2(-h*0.14,-h)
	draw_colored_polygon([base+Vector2(-h*.025,0),tip,base+Vector2(h*.05,0)],c)
	for i in 20:
		var f := rng.randf_range(0.15,0.9)
		var p := base.lerp(tip,f)
		var d := h * (1.0-f*.77) * rng.randf_range(.2,.38) * (-1 if i%2 else 1)
		var t := p + Vector2(d, -h*rng.randf_range(.14,.28))
		draw_colored_polygon([p,p.lerp(t,.55)+Vector2(0,-h*.045),t,p.lerp(t,.4)+Vector2(0,h*.035)],c)
	draw_circle(tip,h*.018,Color("ffcd77"))

func _draw() -> void:
	rng.seed = 2718
	draw_set_transform(Vector2.ZERO,0,size / Vector2(1280,720))
	wash(0,360,Color("082433"),Color("7eb4ad"))
	wash(358,130,Color("7eb4ad"),Color("ffda99"))
	for i in 370:
		draw_circle(Vector2(rng.randf_range(0,1280),rng.randf_range(0,270)),rng.randf_range(.35,1.35),Color(1,.97,.84,rng.randf_range(.1,.85)))
	var sun := Vector2(929,305)
	for i in range(320,105,-3):
		draw_circle(sun,i,Color(1,.83,.46,.008))
	draw_circle(sun,110,Color("ffedbb"),true,-1,true)
	for r in [133,173,245]:
		draw_arc(sun,r,0,TAU,240,Color("fef4c756"),1,true)
	draw_circle(sun+Vector2.from_angle(-.75)*173,6,Color("ffeabb"))
	draw_circle(sun+Vector2.from_angle(-2.26)*245,3,Color("ffeabb"))
	for i in 38:
		var p := Vector2(rng.randf_range(550,1360),rng.randf_range(289,418))
		draw_line(p,p-Vector2(rng.randf_range(20,270),0),Color("fff2cb35"),rng.randf_range(1,4))
	ridge([0,340,500,286,625,355,740,311,805,372,843,366,944,418,1050,354,1170,390,1282,328],Color("86a9a0"),3)
	ridge([0,450,590,387,692,423,757,394,885,438,975,451,1080,382,1100,391,1210,278,1282,209],Color("57898a"),3)
	ridge([0,230,438,265,582,369,638,363,695,424,854,465,938,477,1021,451,1100,440,1250,352,1282,356],Color("32606a"),2)
	wash(476,244,Color("80b2a0"),Color("113647"))
	for i in 940:
		var y := rng.randf_range(478,690)
		var x := rng.randfn(921,(y-422)*.51)
		draw_line(Vector2(x,y),Vector2(x+rng.randf_range(4,63),y),Color(1,.84,.54,rng.randf_range(.06,.56)),rng.randf_range(.5,2))
	ridge([0,178,350,235,438,358,570,384,655,475,845,504,696,527,532,593,402,771,1282,779],Color("1a424c"),2.6)
	ridge([0,179,280,225,513,505,697,575,762,640,917,697,1070,566,1122,551,1172,451,1282,385],Color("0b252e"),4)
	for i in 45:
		var x := rng.randf_range(1020,1340)
		spire(Vector2(x,622-(x-1020)*.59),rng.randf_range(18,90))
	spire(Vector2(1190,530),241)
	spire(Vector2(1145,556),138)
	for i in 65:
		draw_circle(Vector2(rng.randf_range(478,1280),rng.randf_range(448,720)),rng.randf_range(.6,2),Color("ffd986aa"))
	var ink := Color("06141efc")
	draw_polygon([Vector2.ZERO,Vector2(775,0),Vector2(775,720),Vector2(0,720)],
		[ink,Color("06141e00"),Color("06141e00"),ink])
	draw_polygon([Vector2.ZERO,Vector2(640,0),Vector2(640,720),Vector2(0,720)],
		[ink,Color("06141e00"),Color("06141e00"),ink])
	wash(560,160,Color("05131c00"),Color("05131ce8"))
