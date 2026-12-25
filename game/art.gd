extends RefCounted
# 딱지 그림
static func icon(ci,p,r_,kind,col):
	# 딱지 그림
	var P=func(a): return PackedVector2Array(a.map(func(q): return p+Vector2(q[0],q[1])*r_))
	match kind:
		"bolt": ci.draw_colored_polygon(P.call([[.15,-.9],[-.5,.1],[-.05,.1],[-.2,.9],[.5,-.2],[.05,-.2]]),col)
		"down": ci.draw_colored_polygon(P.call([[-.25,-.8],[.25,-.8],[.25,0.],[.65,0.],[0.,.8],[-.65,0.],[-.25,0.]]),col)
		"up": for i in 3: ci.draw_polyline(P.call([[-.5,.5-i*.45],[0.,.05-i*.45],[.5,.5-i*.45]]),col,r_*.2)
		"fire": ci.draw_colored_polygon(P.call([[0.,-.95],[.3,-.35],[.6,-.1],[.55,.5],[0.,.85],[-.55,.5],[-.6,0.],[-.3,-.1]]),col)
		"magnet":
			ci.draw_arc(p-Vector2(0,r_*.1),r_*.5,PI,TAU,16,col,r_*.32)
			for s in [-1,1]: ci.draw_line(p+Vector2(s*.5,-.1)*r_,p+Vector2(s*.5,.6)*r_,col,r_*.32)
		"chain": for i in 3: ci.draw_arc(p+Vector2((i-1)*.5,0.)*r_,r_*.32,0,TAU,16,col,r_*.13)
		"eye":
			ci.draw_arc(p,r_*.65,0,TAU,24,col,r_*.16)
			ci.draw_circle(p,r_*.25,col)
		"rail":
			for s in [-.4,.4]: ci.draw_line(p+Vector2(-.8,s*.5+.2)*r_,p+Vector2(.8,s*.5-.2)*r_,col,r_*.14)
			for i in 4: ci.draw_line(p+Vector2(-.6+i*.4,-.35+.15-i*.1)*r_,p+Vector2(-.6+i*.4,.35+.15-i*.1)*r_,col,r_*.10)
		"spin":
			var a=[]
			for i in 26: a.append([cos(i*.55)*(.1+i*.030),sin(i*.55)*(.1+i*.030)])
			ci.draw_polyline(P.call(a),col,r_*.15)
		"snack":
			ci.draw_circle(p,r_*.42,col)
			for s in [-1,1]: ci.draw_colored_polygon(P.call([[s*.35,0.],[s*.9,-.4],[s*.9,.4]]),col)
		"ball":
			ci.draw_circle(p,r_*.62,col)
			ci.draw_arc(p+Vector2(-.5,-.5)*r_,r_*.7,.1,1.4,10,Color("1d1222"),r_*.08)
		_: ci.draw_colored_polygon(P.call([[0.,-.9],[.45,-.1],[.55,.35],[.3,.75],[0.,.85],[-.3,.75],[-.55,.35],[-.45,-.1]]),col)

