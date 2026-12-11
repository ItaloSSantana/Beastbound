extends RefCounted

const EXTRA_TALENT_POINTS := 100

static func enabled() -> bool:
	return OS.is_debug_build() and OS.get_cmdline_user_args().has("--talent-test")
