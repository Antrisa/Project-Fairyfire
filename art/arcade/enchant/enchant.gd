extends RefCounted
# Draw from a CanvasItem's _draw callback. No inventory or rule changes.
const ROOT := "res://art/arcade/enchant/"
const SIZES := {"spell":Vector2(132,19),"patron":Vector2(30,26),"portrait":Vector2(60,52),"tile":Vector2(118,58)}
const STYLES := ["","rainbow","gilded","shadow","glass"]
const FRAME := preload("frame.png")
const SIDE := preload("sidebar.png")
static var textures := {}

static func normalize(seal:String) -> String:
    match seal.to_lower():
        "red","rainbow": return "rainbow"
        "gold","gilt","gilded": return "gilded"
        "shadow","dark": return "shadow"
        "glass": return "glass"
    return ""

static func cell(t:float,offset:int=0) -> int:
    return posmod(floori(t*24.0)+offset,48)

static func overlay(canvas:CanvasItem,kind:String,area:Rect2,seal:String,t:float,offset:int=0,strength:float=1.0) -> void:
    var effect := normalize(seal)
    if effect.is_empty() or not SIZES.has(kind) or strength<=0.0: return
    var name0 := kind+"_"+effect
    if not textures.has(name0): textures[name0]=load(ROOT+name0+".png")
    var im:Texture2D = textures[name0]
    var n := cell(t,offset)
    var size0:Vector2 = SIZES[kind]
    var crop := area.size.min(size0)
    var begin := Vector2(n%8,floori(n/8.0))*size0+((size0-crop)*0.5).floor()
    var dst := Rect2(area.position.round(),area.size.round())
    canvas.draw_texture_rect_region(im,dst,Rect2(begin,crop),Color(1,1,1,clampf(strength,0,1)))

static func marked(canvas:CanvasItem,kind:String,area:Rect2,seal:String,dark:bool,t:float,offset:int=0,strength:float=1) -> void:
    var both := dark and normalize(seal) not in ["","shadow"]
    if dark: overlay(canvas,kind,area,"shadow",t,offset,strength)
    if not dark or both: overlay(canvas,kind,area,seal,t,offset,strength*(0.72 if both else 1.0))
    if both:
        # Keep a separate shadow marker when a coloured seal shares the item.
        var p := area.position.round()+Vector2(2,2)
        if kind=="spell": p=area.position.round()+Vector2(15,6)
        canvas.draw_rect(Rect2(p,Vector2(6,7)),Color("#0d0a18"))
        canvas.draw_rect(Rect2(p+Vector2(1,1),Vector2(4,5)),Color("#b995e8"))
        canvas.draw_rect(Rect2(p+Vector2(3,1),Vector2(3,4)),Color("#0d0a18"))

static func sidebar(canvas:CanvasItem,p:Rect2) -> void:
    # Hold the top and bottom details in place when panel height changes.
    var h := roundi(p.size.y)
    if p.size==Vector2(150,323):
        canvas.draw_texture(SIDE,p.position.round())
        return
    if h<260 or roundi(p.size.x)!=150:
        canvas.draw_texture_rect(SIDE,p,false)
        return
    var top := p.position.round()
    canvas.draw_texture_rect_region(SIDE,Rect2(top,Vector2(150,240)),Rect2(0,0,150,240))
    var end := mini(44,h-240)
    var y := 240
    while y<h-end:
        var rows := mini(32,h-end-y)
        canvas.draw_texture_rect_region(SIDE,Rect2(top+Vector2(0,y),Vector2(150,rows)),Rect2(0,240,150,rows))
        y+=rows
    canvas.draw_texture_rect_region(SIDE,Rect2(top+Vector2(0,h-end),Vector2(150,end)),Rect2(0,323-end,150,end))
