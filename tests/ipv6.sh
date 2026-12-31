#!/bin/sh

cd "$(dirname "$0")/.." || exit 1
. ./ardnspod

# Simulate Linux iproute2 output without needing a PPP connection.
uname() { echo Linux; }
ip() {
    case "$*" in
        '-o -6 route get 100::1') printf '%s\n' "$routeLine" ;;
        '-o -6 addr show dev ppp0 scope global') printf '%s\n' "$addresses" ;;
        *) return 1 ;;
    esac
}
arRequest() { echo '2600::99'; }

expect() {
    expected=$1
    shift
    actual=$("$@") || exit 1
    if [ "$actual" != "$expected" ]; then
        echo "$*: expected $expected, got $actual" >&2
        exit 1
    fi
}

temporary=240e:38f:8e2b:9678:4c56:30b8:cc33:7fa1
stable=240e:38f:8e2b:9678:1d22:b0d7:5a70:a498
routeLine="100::1 from :: dev ppp0 src $temporary metric 1024"
addresses="24: ppp0    inet6 $temporary/64 scope global temporary dynamic
24: ppp0    inet6 240e:38f:8e2b:9678:c085:55d9:4908:a302/64 scope global temporary deprecated dynamic
24: ppp0    inet6 $stable/64 scope global dynamic mngtmpaddr"
expect "$stable" arWanIp6
expect "$stable" arDevIp6 ppp0

addresses="24: ppp0    inet6 fd00::1/64 scope global
24: ppp0    inet6 2600::1/64 scope global deprecated
24: ppp0    inet6 2600::2/64 scope global tentative
24: ppp0    inet6 2600::3/64 scope global dadfailed"
if arDevIp6 ppp0 2>/dev/null; then
    echo 'Expected failure when the interface has no usable IPv6 address' >&2
    exit 1
fi
addresses="$addresses
24: ppp0    inet6 $temporary/64 scope global temporary dynamic"
expect "$temporary" arWanIp6
expect "$temporary" arDevIp6 ppp0

addresses="24: ppp0    inet6 2600::4/64 scope global
24: ppp0    inet6 $stable/64 scope global dynamic mngtmpaddr"
routeLine="100::1 via fe80::1 dev ppp0 src $stable metric 1024"
expect "$stable" arWanIp6
expect '2600::4' arDevIp6 ppp0

addresses=''
expect "$stable" arWanIp6
routeLine=''
expect '2600::99' arWanIp6
