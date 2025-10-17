extends Node3D

@export var speeder: Node3D
@export var atat_leg: Node3D
@export var segment_length := 0.5
@export var segment_mass := 0.1
@export var constraint_stiffness := 100.0
@export var constraint_damping := 5.0
@export var rope_thickness := 0.05
@export var gravity := Vector3(0, -9.8, 0)
@export var constraint_iterations := 5
@export var max_segments := 1500

var points: Array[Vector3] = []
var old_points: Array[Vector3] = []
var is_active := false

var immediate_mesh: ImmediateMesh
var mesh_instance: MeshInstance3D

func _ready():
	mesh_instance = MeshInstance3D.new()
	immediate_mesh = ImmediateMesh.new()
	mesh_instance.mesh = immediate_mesh
	add_child(mesh_instance)
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.0, 0.0, 0.0, 1.0)
	material.roughness = 0.0
	mesh_instance.material_override = material
	
	mesh_instance.visible = false

func start_rope():
	"""Initialize and start building the rope"""
	if not speeder:
		push_error("Cannot start rope: speeder not assigned!")
		return
	
	points.clear()
	old_points.clear()
	
	points.append(speeder.global_position)
	old_points.append(speeder.global_position)
	
	is_active = true
	mesh_instance.visible = true
	print("Rope started")

func stop_rope():
	"""Stop the rope physics and building"""
	is_active = false
	print("Rope stopped")

func destroy_rope():
	"""Completely destroy and clear the rope"""
	points.clear()
	old_points.clear()
	is_active = false
	
	immediate_mesh.clear_surfaces()
	mesh_instance.visible = false
	print("Rope destroyed")

func _physics_process(delta):
	if not is_active or not speeder:
		return
	
	if points.is_empty() or points[0].distance_to(speeder.global_position) > segment_length:
		points.insert(0, speeder.global_position)
		old_points.insert(0, speeder.global_position)
		
		if points.size() > max_segments:
			points.pop_back()
			old_points.pop_back()
	else:
		points[0] = speeder.global_position
		old_points[0] = speeder.global_position
	
	apply_forces(delta)
	apply_constraints()
	
	if atat_leg and points.size() > 1:
		points[-1] = atat_leg.global_position
		old_points[-1] = atat_leg.global_position
	
	update_rope_mesh()

func apply_forces(delta):
	var start_index = 1
	var end_index = points.size() - 1
	
	if atat_leg:
		end_index -= 1
	
	for i in range(start_index, end_index + 1):
		if i >= points.size():
			break
			
		var velocity = (points[i] - old_points[i]) / delta
		old_points[i] = points[i]
		
		velocity += gravity * delta
		
		velocity *= (1.0 - constraint_damping * delta)
		
		points[i] += velocity * delta

func apply_constraints():
	for _iteration in range(constraint_iterations):
		for i in range(points.size() - 1):
			var p1 = points[i]
			var p2 = points[i + 1]
			var delta_pos = p2 - p1
			var distance = delta_pos.length()
			
			if distance == 0:
				continue
			
			var difference = (distance - segment_length) / distance
			var offset = delta_pos * difference * 0.5
			
			if i > 0:
				points[i] += offset
			
			var is_last = (i == points.size() - 2)
			if not is_last or not atat_leg:
				points[i + 1] -= offset

func update_rope_mesh():
	immediate_mesh.clear_surfaces()
	
	if points.size() < 2:
		return
	
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	
	var segments_per_circle = 8
	
	for i in range(points.size() - 1):
		var p1 = points[i]
		var p2 = points[i + 1]
		var direction = (p2 - p1).normalized()
		
		if direction.length_squared() < 0.001:
			continue
		
		var perp1 = direction.cross(Vector3.UP if abs(direction.y) < 0.9 else Vector3.RIGHT).normalized()
		var perp2 = direction.cross(perp1).normalized()
		
		for j in range(segments_per_circle):
			var angle1 = (float(j) / segments_per_circle) * TAU
			var angle2 = (float(j + 1) / segments_per_circle) * TAU
			
			var offset1 = (perp1 * cos(angle1) + perp2 * sin(angle1)) * rope_thickness
			var offset2 = (perp1 * cos(angle2) + perp2 * sin(angle2)) * rope_thickness
			
			immediate_mesh.surface_add_vertex(p1 + offset1)
			immediate_mesh.surface_add_vertex(p2 + offset1)
			immediate_mesh.surface_add_vertex(p1 + offset2)
			
			immediate_mesh.surface_add_vertex(p1 + offset2)
			immediate_mesh.surface_add_vertex(p2 + offset1)
			immediate_mesh.surface_add_vertex(p2 + offset2)
	
	immediate_mesh.surface_end()
