class_name TStorageAccess
extends RefCounted
## Where projects can live on a phone. Android keeps an app's own folder (`user://`) out of reach of
## the user and of other apps, so with the "All files access" permission (MANAGE_EXTERNAL_STORAGE,
## the one Godot's Android editor asks for) Tessera keeps projects in the shared Documents folder,
## where a file manager or a computer sees them, and any folder can be picked. Without it they stay
## in `user://`. Elsewhere there is nothing to ask.

const PERMISSION: String = "android.permission.MANAGE_EXTERNAL_STORAGE"


## Whether this platform needs the permission to reach shared folders.
static func asks() -> bool:
	return OS.has_feature("android")


## Whether shared folders can be written (always outside Android).
static func has_shared_access() -> bool:
	if not asks():
		return true
	return OS.get_granted_permissions().has(PERMISSION)


## Opens Android's settings page to allow "All files access" for Tessera.
static func request() -> void:
	if asks():
		OS.request_permission(PERMISSION)


## The shared Documents folder of the device ("" when there is none).
static func shared_documents() -> String:
	return OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS, true)


## The shared Downloads folder of the device ("" when there is none).
static func shared_downloads() -> String:
	return OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS, true)
