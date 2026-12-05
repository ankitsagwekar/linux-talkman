# Sourced by the tools: sets $phone (user@host) for ssh/scp to the phone.
#   PHONE=user@host                full override, e.g. PHONE=alice@192.168.1.50
#   PHONE_USER=... / PHONE_HOST=...  override one part
# Default user: the one pmbootstrap created on the phone ("user" in
# pmbootstrap's config); default host: USB networking, 172.16.42.1.
if [ -z "${PHONE:-}" ]; then
	_u="${PHONE_USER:-}"
	if [ -z "$_u" ]; then
		_u=$(sed -n 's/^user *= *//p' "${XDG_CONFIG_HOME:-$HOME/.config}/pmbootstrap_v3.cfg" 2>/dev/null | head -1)
	fi
	if [ -z "$_u" ]; then
		echo "phone user unknown: set PHONE=user@host or PHONE_USER=user" >&2
		exit 1
	fi
	PHONE="$_u@${PHONE_HOST:-172.16.42.1}"
	unset _u
fi
phone="$PHONE"
