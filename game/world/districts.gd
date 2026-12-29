extends RefCounted
const UP:=Vector3.UP
const IRON:=Color("3a4548")
const TRIM:=Color("d3c2a2")
# The order matches Atlas.NAMES. Each district has a skyline and a local trade.
const SHOPS:=[
	["Trailhead","Pine & Pitch","Lodge Bakery","Fir Outfitters","Forest Post"],
	["Alto Books","Luna Optics","Orrery Cafe","Vista Gallery","Astral Hotel"],
	["Foundry Tools","Railway Canteen","Union Tyres","Bay Six","Freight Office"],
	["Citrus Club","Casa Verde","Solana Florist","Lido Salon","Palm Roasters"],
	["Meridian Bank","Avenue Coffee","Linea Design","Exchange Hall","Aurelia Press"],
	["Kiln Studio","Copper Tea","Mesa Leather","Clay Market","Terracotta"],
	["Lotus Garden","Laguna Juices","Reed Nursery","Canopy Cafe","Water Lily"],
	["Anchor Club","Salt House","Marina Supply","Harbour Fish","Blue Sail"],
	["The Regent","Royal Arcade","Pearl Jewels","Crown Cloth","Rose Patisserie"],
	["Deodar Chai","Cedar Wool","Ridge Bakery","Summit Gear","Himalaya Inn"],
	["Paltan Looms","Rajpur Coffee","Doon Sweets","Valley Music","Hill Books"],
	["Ghat Flowers","River Guide","Raft House","Sangam Tea","Ganga Crafts"]]
const HEIGHT:=[12.,24.,15.,15.,74.,12.,16.,26.,39.,14.,20.,13.]
const WINDOW:=[2.25,3.1,2.,3.45,1.85,2.58,3.6,2.7,2.3,2.1,2.5,2.4]
const HOME:=[[5,4],[2,4],[3,1],[0,2],[2,0],[1,3],[4,0],[3,2],[0,5],[5,1],[1,4],[1,5]]
const COLORS:=[["70513e","374b43"],["d1bc9a","718999"],["8e4939","536269"],["d29468","f0dbac"],["304956","839ca5"],["b96142","d39963"],["437b68","b3bb86"],["32768d","d9d5ba"],["c69b65","796050"],["654533","96755c"],["aa6045","e2b579"],["edac68","b85839"]]

static func crown(world:Node3D,p:Vector3,s:Vector2,h:float,n:int,style:int,tone:Color)->void:
	var g:RefCounted=world.g
	var top:=p+UP*h
	var span:=minf(s.x,s.y)
	var wide:=Vector3(s.x*1.94,.31,s.y*1.94)
	var detail:bool=not world.low
	match n:
		0,9,10:
			world.streets.gable(p,s,h,Color("354b40") if n==0 else (Color("96422f") if n==9 else Color("555562")))
			if detail and n==9:
				for j in 2:
					var ledge:=top-UP*(j*3.27+.61)
					g.box("wood",ledge,wide*1.09,Color("80573d"))
					for k in [-1.,1.]:
						var at:Vector3=ledge+Vector3.BACK*k*s.y
						g.box("wood",at+UP*.83,Vector3(s.x*1.99,.11,.15),TRIM)
						for l in 11:g.box("wood",at+UP*.45+Vector3.RIGHT*(l-5)*s.x*.192,Vector3(.11,.91,.14),TRIM)
		1:
			g.box("stripe",top,wide,TRIM)
			if style%2==0:
				g.rod("stripe",top,top+UP*1.23,span*.51,span*.49,TRIM,12)
				g.ball("stripe",top+UP*1.18,span*.48,Color("567c80"),12,6,Vector3(1.,.79,1.))
			else:g.box("stripe",top+UP*1.39,Vector3(s.x,2.78,s.y),tone.darkened(.25))
		2:
			g.box("metal",top,wide,IRON)
			for k in (3 if detail else 1):
				var a:=top+Vector3((k-1)*s.x*.51,0,0)
				var end:=a+UP*(3.+style*1.85)
				g.rod("brick",a,end,1.32,.92,Color("994f39"),8)
				g.rod("stripe",end-UP*.74,end,1.,1.,TRIM,8)
		3,6:
			for j in (maxi(1,floori(h/3.4)) if detail else 1):
				var at:=top-UP*j*3.4
				g.box("stripe",at,wide*1.075,TRIM)
				if n==6 and detail:
					for side in [-1.,1.]:
						var lip:Vector3=at+Vector3(s.x*side,.14,0)
						g.box("wood",lip,Vector3(.58,.32,s.y*1.57),IRON)
						for k in 9:
							var sprig:=lip+Vector3.BACK*(k-4)*s.y*.17
							var r:=Vector3.BACK*s.y*.124
							var lean:=Vector3(side*.56,.91+.28*sin(k),0)
							g.quad("leaf_b",sprig-r,sprig+r,sprig+r+lean,sprig-r+lean)
			if n==3 and style%2==1:world.streets.gable(p,s,h,Color("a44f35"))
		4:
			g.box("stripe",top+UP*1.52,Vector3(s.x*1.35,3.04,s.y*1.35),IRON)
			if style>1:g.rod("metal",top,top+UP*12.,.28,.08,IRON,6)
			if detail:
				for side in [-1.,1.]:
					for j in 5:
						g.box("metal",p+Vector3(side*s.x,h*.5,(j-2)*s.y*.32),Vector3(.44,h+1.,.18),Color("87969a"))
		5:
			g.box("stripe",top,wide,tone.darkened(.17))
			g.box("stripe",top+UP*1.21,Vector3(s.x*.98,2.42,s.y*1.08),tone)
			if detail:
				for k in 9:g.box("wood",top+Vector3((k-4)*s.x*.205,-.78,0),Vector3(.28,.26,s.y*2.13),IRON)
		7:
			g.box("stripe",top,wide,TRIM)
			var mast:=top+UP*7.
			g.rod("metal",top,mast,.16,.083,TRIM,6)
			g.tri("fabric",mast,mast-UP*1.7,mast+Vector3(3.,-.91,.51),Color("d3563f"))
			if detail:
				for j in maxi(1,floori(h/4.)):g.box("stripe",top-UP*(j*4.),wide*1.04,TRIM)
		8:
			for k in 3:
				var f:=1.54-.32*k
				g.box("stripe",top+UP*(k*1.62+.81),Vector3(s.x*f,1.62,s.y*f),tone.lerp(TRIM,k*.28))
				g.box("stripe",top+UP*(k+1)*1.62,Vector3(s.x*f+.45,.22,s.y*f+.45),TRIM)
		11:
			g.box("stripe",top,wide,TRIM)
			g.rod("stripe",top,top+UP*1.68,span*.37,span*.37,tone,8)
			g.rod("roof",top+UP*1.68,top+UP*5.24,span*.46,.15,Color("ab4931"),8)
			g.rod("gold",top+UP*5.,top+UP*6.2,.15,.04,TRIM,6)
