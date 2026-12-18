extends Node3D
# Camada adicional de cenário: mantém a área jogável original e amplia o horizonte
# com relevo, detalhes de obra e vegetação leve para dispositivos móveis.

var mats: Dictionary = {}

func _ready() -> void:
    _make_materials()
    _build_distant_landscape()
    _build_worksite_details()

func _make_materials() -> void:
    mats["earth"] = _material(Color(0.43, 0.29, 0.18))
    mats["earth_light"] = _material(Color(0.58, 0.40, 0.24))
    mats["rock"] = _material(Color(0.38, 0.39, 0.36))
    mats["rock_light"] = _material(Color(0.52, 0.51, 0.44))
    mats["grass"] = _material(Color(0.25, 0.39, 0.16))
    mats["grass_light"] = _material(Color(0.39, 0.49, 0.20))
    mats["wood"] = _material(Color(0.35, 0.22, 0.12))
    mats["metal"] = _material(Color(0.18, 0.22, 0.23), 0.55)
    mats["yellow"] = _material(Color(0.94, 0.62, 0.12), 0.18)
    mats["blue"] = _material(Color(0.12, 0.34, 0.48), 0.12)
    mats["white"] = _material(Color(0.78, 0.79, 0.73))
    mats["tire"] = _material(Color(0.055, 0.06, 0.062))
    mats["rust"] = _material(Color(0.42, 0.20, 0.10), 0.25)

func _material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.88
    m.metallic = metallic
    m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    return m

func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material, scale_value: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.mesh = mesh
    item.position = pos
    item.scale = scale_value
    item.rotation_degrees = rot
    item.material_override = material
    parent.add_child(item)
    return item

func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    return _add_mesh(parent, mesh, pos, material, Vector3.ONE, rot)

func _sphere(parent: Node3D, pos: Vector3, radius: float, scale_value: Vector3, material: Material) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    return _add_mesh(parent, mesh, pos, material, scale_value)

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    return _add_mesh(parent, mesh, pos, material, Vector3.ONE, rot)

func _build_distant_landscape() -> void:
    # Piso de fundo cobre a borda do terreno original sem alterar colisões do canteiro.
    var backdrop := PlaneMesh.new()
    backdrop.size = Vector2(520, 520)
    _add_mesh(self, backdrop, Vector3(0, -1.1, 0), mats["grass"])
    var rng := RandomNumberGenerator.new()
    rng.seed = 731942
    for i in range(30):
        var angle := TAU * float(i) / 30.0
        var distance := rng.randf_range(68.0, 112.0)
        var p := Vector3(cos(angle) * distance, -0.6, sin(angle) * distance)
        var hill := _sphere(self, p, rng.randf_range(7.0, 12.0), Vector3(rng.randf_range(1.4, 2.5), rng.randf_range(0.55, 1.0), rng.randf_range(1.2, 2.1)), mats["earth"] if i % 3 == 0 else mats["grass"])
        hill.name = "DistantRollingHill"
    # Morros rochosos em silhueta, afastados da área operacional.
    for i in range(11):
        var angle := TAU * (float(i) + 0.35) / 11.0
        var distance := rng.randf_range(105.0, 145.0)
        var height := rng.randf_range(12.0, 23.0)
        var p := Vector3(cos(angle) * distance, height * 0.35 - 1.0, sin(angle) * distance)
        _sphere(self, p, height, Vector3(1.25, 0.8, 1.0), mats["rock"])
        _sphere(self, p + Vector3(0, height * 0.34, 0), height * 0.62, Vector3(1.0, 0.85, 0.9), mats["rock_light"])

func _build_worksite_details() -> void:
    # Pilhas de solo com silhueta irregular em vez de blocos retangulares.
    _stockpile(Vector3(-27.0, 0.0, 15.0), Vector3(4.8, 1.55, 3.8), mats["rock"])
    _stockpile(Vector3(28.0, 0.0, -13.0), Vector3(5.4, 1.8, 4.2), mats["earth"])
    _stockpile(Vector3(26.0, 0.0, 27.0), Vector3(4.2, 1.35, 3.5), mats["earth_light"])
    # Tubos de drenagem empilhados perto da oficina.
    for row in range(2):
        for col in range(3):
            var p := Vector3(-17.0 + float(col) * 1.35, 0.62 + float(row) * 0.92, -27.0)
            var pipe := _cylinder(self, p, 0.48, 1.25, mats["white"], Vector3(0, 0, 90))
            pipe.name = "ConcreteDrainPipe"
            _cylinder(self, p + Vector3(0, 0.0, 0.64), 0.39, 0.025, mats["rock"], Vector3(0, 0, 90))
    # Barris de combustível, cones e paletes para dar escala ao pátio.
    for i in range(5):
        var x := -25.0 + float(i % 3) * 1.05
        var z := -8.0 + float(i / 3) * 1.15
        _cylinder(self, Vector3(x, 0.58, z), 0.38, 1.16, mats["blue"] if i % 2 == 0 else mats["rust"])
        _cylinder(self, Vector3(x, 1.17, z), 0.39, 0.07, mats["metal"])
    for i in range(8):
        var x := -10.0 + float(i) * 2.8
        _traffic_cone(Vector3(x, 0.0, 11.0))
    for i in range(4):
        _pallet(Vector3(19.0 + float(i % 2) * 2.2, 0.0, -24.0 + float(i / 2) * 1.6))
    # Pneus sobressalentes e pequenas pilhas de material.
    for i in range(3):
        var tire := _cylinder(self, Vector3(25.0 + float(i) * 1.05, 0.42, 21.0), 0.58, 0.34, mats["tire"], Vector3(0, 0, 90))
        tire.name = "SpareHeavyTyre"
        _cylinder(self, Vector3(25.0 + float(i) * 1.05, 0.43, 21.0), 0.27, 0.36, mats["metal"], Vector3(0, 0, 90))
    # Pedras e tufos nas margens, sem invadir a faixa principal de circulação.
    var rng := RandomNumberGenerator.new()
    rng.seed = 48127
    for i in range(54):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * rng.randf_range(25.0, 38.0)
        var z := rng.randf_range(-33.0, 34.0)
        if absf(z) < 9.0:
            continue
        _sphere(self, Vector3(x, 0.18, z), rng.randf_range(0.22, 0.62), Vector3(1.3, 0.65, 1.0), mats["rock"] if i % 3 == 0 else mats["rock_light"])
    # Iluminação de pátio com postes simples e luminárias emissivas.
    for x in [-31.0, 31.0]:
        for z in [-20.0, 20.0]:
            _cylinder(self, Vector3(x, 4.0, z), 0.12, 8.0, mats["metal"])
            _box(self, Vector3(x, 7.8, z), Vector3(1.15, 0.18, 0.5), mats["yellow"])
            var lamp_mat := StandardMaterial3D.new()
            lamp_mat.albedo_color = Color(1.0, 0.82, 0.48)
            lamp_mat.emission_enabled = true
            lamp_mat.emission = Color(1.0, 0.62, 0.25)
            _box(self, Vector3(x, 7.66, z), Vector3(0.82, 0.06, 0.34), lamp_mat)

func _stockpile(center: Vector3, dimensions: Vector3, material: Material) -> void:
    _sphere(self, center + Vector3(0, dimensions.y * 0.52, 0), 1.0, Vector3(dimensions.x, dimensions.y * 0.52, dimensions.z), material)
    _sphere(self, center + Vector3(dimensions.x * 0.28, dimensions.y * 0.44, dimensions.z * 0.12), 1.0, Vector3(dimensions.x * 0.56, dimensions.y * 0.42, dimensions.z * 0.58), material)

func _traffic_cone(pos: Vector3) -> void:
    _cylinder(self, pos + Vector3(0, 0.09, 0), 0.28, 0.18, mats["white"])
    var cone := CylinderMesh.new()
    cone.top_radius = 0.035
    cone.bottom_radius = 0.19
    cone.height = 0.62
    _add_mesh(self, cone, pos + Vector3(0, 0.48, 0), mats["yellow"])
    _cylinder(self, pos + Vector3(0, 0.58, 0), 0.12, 0.075, mats["white"])

func _pallet(pos: Vector3) -> void:
    for i in range(4):
        _box(self, pos + Vector3(-0.58 + float(i) * 0.38, 0.12, 0), Vector3(0.12, 0.22, 1.25), mats["wood"])
    for z in [-0.48, 0.0, 0.48]:
        _box(self, pos + Vector3(0, 0.26, z), Vector3(1.55, 0.12, 0.16), mats["wood"])
