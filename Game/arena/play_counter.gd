extends Node

# One report on the first live gameplay tick of each process. The marker is
# shared by updates and portable copies using the same Godot user directory.
const ENDPOINT := "https://rtgdzqiqlufjjwylnhfm.supabase.co/rest/v1/rpc/eh_record_play"
const PUBLIC_KEY := "sb_publishable_NHSlrbs8q0fB-wH4YZGk6A_W2puzI59"
const MARKER := "user://play-counted-v1"
var attempted := false

func record():
	if attempted: return
	attempted = true
	var http := HTTPRequest.new()
	http.timeout = 7.
	http.max_redirects = 0
	http.body_size_limit = 2048
	add_child(http)
	var first := not FileAccess.file_exists(MARKER)
	http.request_completed.connect(func(result, status, _headers, _body):
		if first: remember_success(result, status, MARKER)
		http.queue_free()
	, CONNECT_ONE_SHOT)
	var headers := PackedStringArray(["Content-Type: application/json", "apikey: " + PUBLIC_KEY])
	if http.request(ENDPOINT, headers, HTTPClient.METHOD_POST, payload(first)) != OK:
		http.queue_free()

static func payload(first: bool) -> String:
	return JSON.stringify({"first_play": first})

static func remember_success(result: int, status: int, path: String):
	if result != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300: return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file: file.close()
