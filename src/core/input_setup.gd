class_name InputSetup
extends RefCounted

# 运行时注册输入动作，避免手改 project.godot 的 input 段。
# 使用 physical_keycode，兼容非 QWERTY 布局。

const ACTIONS := {
	"move_left": [KEY_LEFT, KEY_A],
	"move_right": [KEY_RIGHT, KEY_D],
	"accelerate": [KEY_UP, KEY_W],
	"brake": [KEY_DOWN, KEY_S],
	"jump": [KEY_SPACE, KEY_J],
	"pause": [KEY_ESCAPE, KEY_P],
	"restart": [KEY_R],
	"back": [KEY_ESCAPE],
}

# UI 动作与游戏动作共用同一套物理按键，方便菜单里直接复用。
const ACTION_LABELS := {
	"move_left": "左移",
	"move_right": "右移",
	"accelerate": "加速",
	"brake": "减速",
	"jump": "跳跃",
	"pause": "暂停",
	"restart": "重试",
}


static func install() -> void:
	for action in ACTIONS.keys():
		var name: StringName = StringName(action)
		if InputMap.has_action(name):
			InputMap.action_erase_events(name)
		else:
			InputMap.add_action(name)
		for key in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(name, ev)


## 重新绑定某个动作到指定物理键（设置界面用）
static func rebind(action: StringName, key: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	else:
		InputMap.action_erase_events(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


## 读取某个动作当前绑定的第一个键，用于设置界面展示
static func primary_key(action: StringName) -> int:
	if not InputMap.has_action(action):
		return KEY_NONE
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return ev.physical_keycode
	return KEY_NONE
