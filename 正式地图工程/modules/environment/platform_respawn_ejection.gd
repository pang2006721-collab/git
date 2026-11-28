extends RefCounted
## Resolve bodies before restoring a broken platform's solid collision.
const ACTOR_MASK := 2 | 128
const CLEARANCE := 6.0
const KICK_SPEED := 420.0

static func clear_overlaps(platform: PhysicsBody2D, polygon: CollisionPolygon2D) -> bool:
    var space := platform.get_world_2d().direct_space_state
    var bodies: Dictionary = {}
    var platform_rid := platform.get_rid()
    for index in PhysicsServer2D.body_get_shape_count(platform_rid):
        var query := PhysicsShapeQueryParameters2D.new()
        query.shape_rid = PhysicsServer2D.body_get_shape(platform_rid,index)
        query.transform = platform.global_transform * PhysicsServer2D.body_get_shape_transform(platform_rid,index)
        query.collision_mask = ACTOR_MASK
        for hit in space.intersect_shape(query,128):
            var body = hit.collider
            if body is CharacterBody2D and (body.collision_mask & platform.collision_layer) != 0 and (body.is_in_group("hell_players") or body.is_in_group("hell_flying_enemies")):
                bodies[body.get_instance_id()] = body
    var surface := Rect2(polygon.to_global(polygon.polygon[0]),Vector2.ZERO)
    for point in polygon.polygon: surface=surface.expand(polygon.to_global(point))
    var cleared := true
    for body: CharacterBody2D in bodies.values():
        var bounds := _body_bounds(body)
        if not bounds.has_area():
            cleared=false
            continue
        var moves: Array[Vector2] = [
            Vector2(0,surface.position.y-bounds.end.y-CLEARANCE),
            Vector2(surface.position.x-bounds.end.x-CLEARANCE,0),
            Vector2(surface.end.x-bounds.position.x+CLEARANCE,0),
            Vector2(0,surface.end.y-bounds.position.y+CLEARANCE)]
        moves.sort_custom(func(a: Vector2,b: Vector2):return a.length_squared()<b.length_squared())
        # If an adjacent wall blocks the nearest exits, also try lifting above it.
        for extra in [64.0,128.0,256.0]:
            moves.append(Vector2(0,surface.position.y-bounds.end.y-CLEARANCE-extra))
        var moved := false
        for move in moves:
            if not _destination_clear(body,platform,move):continue
            body.global_position += move
            var direction := move.normalized()
            body.velocity += direction*maxf(0.0,KICK_SPEED-body.velocity.dot(direction))
            moved=true
            break
        # Keep the platform non-solid and retry next physics frame if no safe exit exists.
        if not moved:cleared=false
    return cleared

static func _body_bounds(body: CharacterBody2D) -> Rect2:
    var result := Rect2()
    var found := false
    for child in body.get_children():
        if not child is CollisionShape2D or child.disabled or child.shape==null:continue
        var rect: Rect2=child.shape.get_rect()
        for point in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]:
            var world: Vector2=child.to_global(point)
            if found:result=result.expand(world)
            else:
                result=Rect2(world,Vector2.ZERO)
                found=true
    return result

static func _destination_clear(body: CharacterBody2D, platform: PhysicsBody2D, move: Vector2) -> bool:
    var rid := body.get_rid()
    for index in PhysicsServer2D.body_get_shape_count(rid):
        var query := PhysicsShapeQueryParameters2D.new()
        query.shape_rid=PhysicsServer2D.body_get_shape(rid,index)
        query.transform=body.global_transform*PhysicsServer2D.body_get_shape_transform(rid,index)
        query.transform.origin+=move
        query.collision_mask=body.collision_mask | 8
        query.exclude=[rid,platform.get_rid()]
        if not body.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():return false
    return true
