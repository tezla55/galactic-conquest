class_name WindowKeeper
extends RefCounted


const SCRIPT_PATH := "user://gc_background.ps1"
const IMAGES: Array[String] = ["kyber_starwarsbattlefrontii", "starwarsbattlefrontii", "kyber_launcher", "kyber_cli"]
const DEFAULT_SECONDS := 150
static var _runs: int = 0


static func script_text(images: Array[String], seconds: int, stop_path: String = "") -> String:
	var names := PackedStringArray()
	for image in images:
		names.append("'%s'" % image)
	return "\r\n".join(PackedStringArray([
		"Add-Type @\"",
		"using System; using System.Runtime.InteropServices;",
		"public class GcWin { [DllImport(\"user32.dll\")] public static extern bool ShowWindowAsync(IntPtr h, int c); }",
		"\"@",
		"$names = @(%s)" % ",".join(names),
		"$end = (Get-Date).AddSeconds(%d)" % seconds,
		"$seen = @{}",
		"while ((Get-Date) -lt $end) {",
	] + ([
		"  if (Test-Path -LiteralPath '%s') { break }" % stop_path.replace("'", "''"),
	] if stop_path != "" else []) + [
		"  foreach ($p in Get-Process -Name $names -ErrorAction SilentlyContinue) {",
		"    $h = $p.MainWindowHandle",
		"    if ($h -ne 0 -and -not $seen.ContainsKey([string]$h)) {",
		"      $seen[[string]$h] = $true",
		"      [void][GcWin]::ShowWindowAsync($h, 7)",
		"    }",
		"  }",
		"  Start-Sleep -Milliseconds 250",
		"}",
		"",
	]))


static func start(seconds: int = DEFAULT_SECONDS, images: Array[String] = IMAGES) -> String:
	if OS.get_name() != "Windows":
		return ""
	_runs += 1
	var stop_path := ProjectSettings.globalize_path("user://gc_background_%d_%d.stop" % [OS.get_process_id(), _runs])
	var script_path := ProjectSettings.globalize_path("user://gc_background_%d.ps1" % _runs)
	var file := FileAccess.open(script_path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(script_text(images, seconds, stop_path))
	file.close()
	OS.create_process("powershell", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
		"-ExecutionPolicy", "Bypass", "-File", script_path])
	return stop_path


static func stop(stop_path: String) -> void:
	if stop_path == "":
		return
	var file := FileAccess.open(stop_path, FileAccess.WRITE)
	if file != null:
		file.store_string("stop")
		file.close()
