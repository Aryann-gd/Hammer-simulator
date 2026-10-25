@tool
extends Node3D

## ShopBooth setup script applying PBR materials and textures to shop.glb

func _ready() -> void:
	_apply_materials()


func _apply_materials() -> void:
	var mesh = find_child("shopbase", true, false)
	if not mesh:
		var model = get_node_or_null("ShopModel")
		if model:
			mesh = model.find_child("shopbase", true, false)
			
	if mesh and mesh is MeshInstance3D:
		var m_planks = preload("res://assets/materials/m_shop_planks.tres")
		var m_counter = preload("res://assets/materials/m_shop_counter.tres")
		var m_wood = preload("res://assets/materials/m_shop_wood.tres")
		var m_banner = preload("res://assets/materials/m_shop_banner.tres")

		if m_planks:
			mesh.set_surface_override_material(0, m_planks)
		if m_counter:
			mesh.set_surface_override_material(1, m_counter)
		if m_wood:
			mesh.set_surface_override_material(2, m_wood)
		if m_banner:
			mesh.set_surface_override_material(3, m_banner)
