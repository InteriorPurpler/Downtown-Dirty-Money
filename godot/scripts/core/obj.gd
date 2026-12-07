## Obj — базовый объект сущностей (машины, люди, дома, пропсы, миссии).
## Сравнивается по ссылке (как объекты в JS), объявленные поля работают быстро,
## а необъявленные поля можно добавлять на лету: чтение отсутствующего даёт null (как undefined в JS).
class_name Obj
extends RefCounted

var _dyn := {}

func _get(property: StringName):
	return _dyn.get(property)

func _set(property: StringName, value) -> bool:
	_dyn[property] = value
	return true

## Значение поля или def, если поле не задано/равно null
func gd(key: StringName, def = null):
	var v = get(key)
	return def if v == null else v

func has(key: StringName) -> bool:
	return get(key) != null

## Заполнить поля из словаря
func fill(d: Dictionary) -> Obj:
	for k in d:
		set(k, d[k])
	return self

static func from(d: Dictionary) -> Obj:
	return Obj.new().fill(d)
