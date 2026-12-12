extends RefCounted

# Native 640 x 360 table coordinates. All positions refer to sprite centers.
const SLOT := Vector2(0,17)
const RELEASE_TIME := 0.43
const SIZE := Vector2(30,42)

static func release_point(index:int,anchor:Vector2=Vector2(241,113)) -> Vector2:
    # Screen-right hand on the table. The Piper keeps hold of her pipes.
    var delta := Vector2(14,55)
    if index==0: delta=Vector2(5,55)
    if index>=9: delta=Vector2(8,55)
    return anchor+delta

# Returns a center, angle and the number of visible rows at the bottom of the back.
# Use the actual card owner for the route. Order alone is not a reliable indicator.
static func pose(player:bool,age:float,target:Vector2,shoe:Vector2,fingers:Vector2) -> Vector4:
    if age<0.0: return Vector4.ZERO
    if age>=RELEASE_TIME: return Vector4(target.x,target.y,0,42)
    var t := age/RELEASE_TIME
    if player:
        var mouth := shoe+SLOT
        var rows := roundf(42.0*clampf(age/0.18,0.0,1.0))
        var u := clampf((age-0.063)/(RELEASE_TIME-0.063),0,1)
        var slide := smoothstep(0.0,1.0,u)
        var vx := lerpf(mouth.x,target.x,slide)
        var vy := lerpf(mouth.y+rows*0.5,target.y,slide)
        var angle := 0.19*sin(PI*slide)
        return Vector4(vx,vy,angle,rows)
    # Dealer release always starts under the hand, independent of shoe position.
    var spread := smoothstep(0.0,1.0,t)
    var rows := roundf(42.0*clampf(age/0.17,0,1))
    var vx := lerpf(fingers.x,target.x,spread)
    var vy := lerpf(fingers.y+rows*0.5,target.y,spread)
    var angle := (-0.13 if target.x<fingers.x else 0.09)*sin(PI*t)
    return Vector4(vx,vy,angle,rows)
