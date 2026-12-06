extends RefCounted
# Runtime GLB equipment socket; model axes and grip offsets are experimental.
static func skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := skeleton(child)
		if found != null:
			return found
	return null

static func hand_index(sk: Skeleton3D, right: bool) -> int:
	# Explicit profile for the pinned CesiumMan test rig (distal arm, not a finger joint).
	# Names were observed in Actions #4. The grip transform still needs visual calibration.
	if sk.find_bone("Skeleton_torso_joint_1") >= 0:
		var mapped := sk.find_bone("Skeleton_arm_joint_R__3_" if right else "Skeleton_arm_joint_L__4_")
		if mapped >= 0:
			return mapped
	var side: String = "right" if right else "left"
	var short: String = "r" if right else "l"
	for i in range(sk.get_bone_count()):
		var raw: String = sk.get_bone_name(i).to_lower()
		var name := raw.replace(".","_").replace("-","_").replace(":","_")
		if not ("hand" in name or "wrist" in name):
			continue
		if "finger" in name or "thumb" in name or "index" in name:
			continue
		if side in name or name.ends_with("_"+short) or name.begins_with(short+"_") or ("_"+short+"_") in name:
			return i
	return -1

static func load_model(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path),state) != OK:
		return null
	return doc.generate_scene(state) as Node3D

static func attach(model: Node3D, path: String, right: bool) -> BoneAttachment3D:
	var sk := skeleton(model)
	if sk == null:
		return null
	var idx := hand_index(sk,right)
	if idx < 0:
		return null
	var item := load_model(path)
	if item == null:
		return null
	var socket := BoneAttachment3D.new()
	sk.add_child(socket)
	socket.bone_idx = idx
	socket.add_child(item)
	return socket
