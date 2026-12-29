class_name DebrisBody
extends RigidBody3D
## Динамический обломок воксельного мира (оторвавшийся кусок стены, дерева, мебели).
## В _integrate_forces читает настоящие контакты физики (точку, нормаль, второй объект) и по падению
## скорости на удар оценивает его силу. Мир получает событие контакта: статика крошится в точке удара,
## тело крошится и раскалывается по трещине. Тяжёлый обломок, упавший на перекрытие, проламывает его
## и дробится сам — каскад разрушения, как в Teardown.

## Ссылка на мир, которому принадлежит тело.
var voxel_world: VoxelWorld = null
## Сколько тиков физики тело не сообщает об ударах после появления (чтобы не сработали
## контакты с соседними кусками в момент отрыва).
var contact_grace := 0
## Пауза между сообщениями об ударах (в тиках физики).
var contact_cooldown := 0

# Скорости на двух предыдущих тиках: нужно, потому что физика сообщает о контакте уже после того,
# как погасила часть скорости, и полную скорость удара видно только на пару тиков раньше.
var _vel_prev := Vector3.ZERO
var _vel_prev2 := Vector3.ZERO


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var vel := state.linear_velocity
	var n := state.get_contact_count()
	if voxel_world == null or not is_instance_valid(voxel_world):
		_remember(vel)
		return
	if contact_grace > 0:
		contact_grace -= 1
		_remember(vel)
		return
	if contact_cooldown > 0:
		contact_cooldown -= 1
		_remember(vel)
		return
	if n <= 0:
		_remember(vel)
		return
	# Потеря скорости: максимум из падения за последний тик и за позапрошлый (до начала контакта).
	var dv := maxf((_vel_prev - vel).length(), (_vel_prev2 - vel).length())
	var pre_vel := _vel_prev2 if _vel_prev2.length_squared() > _vel_prev.length_squared() else _vel_prev
	_remember(vel)
	if dv < VoxelWorld.CONTACT_MIN_DV:
		return
	# Из нескольких точек контакта берём ту, чья нормаль сильнее всего смотрит навстречу движению.
	var best := 0
	if n > 1 and pre_vel.length_squared() > 0.04:
		var best_dot := -2.0
		for i in n:
			var nrm := state.get_contact_local_normal(i)
			var d := -(pre_vel.normalized().dot(nrm))
			if d > best_dot:
				best_dot = d
				best = i
	var other := state.get_contact_collider_object(best)
	if other == self:
		return
	# Точка и нормаль контакта в мировых координатах; нормаль смотрит из статики в тело.
	var point := state.get_contact_local_position(best)
	var normal := state.get_contact_local_normal(best)
	if voxel_world.contact_debug:
		print("DBG   dv=%.2f pt=%s nrm=%s vel=%s other=%s" % [dv, str(point), str(normal), str(pre_vel), str(other)])
	voxel_world.queue_body_contact(self, point, normal, dv, pre_vel, other)
	contact_cooldown = VoxelWorld.CONTACT_COOLDOWN_TICKS


func _remember(vel: Vector3) -> void:
	_vel_prev2 = _vel_prev
	_vel_prev = vel
