extends SceneTree
## Escreve build/update/update.json para o pacote build/update/ucla_update.pck (versão, tamanho, sha256 e a
## assinatura das classes). Chamado por tools/build_android.ps1 durante gerar_apk.bat.

const UpdaterScript := preload("res://scripts/net/updater.gd")

func _init() -> void:
	var folder := ProjectSettings.globalize_path("res://build/update/")
	var pack := folder + "ucla_update.pck"
	if not FileAccess.file_exists(pack):
		printerr("Falta ", pack)
		quit(1)
		return
	var info := {
		"version": str(ProjectSettings.get_setting("application/config/version", "0.0")),
		"size": FileAccess.open(pack, FileAccess.READ).get_length(),
		"sha256": FileAccess.get_sha256(pack),
		"classes": UpdaterScript.class_signature(),
	}
	var out := FileAccess.open(folder + "update.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(info))
	out.close()
	print("update.json: versão %s, %d bytes" % [info["version"], info["size"]])
	quit(0)
