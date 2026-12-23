#!/bin/sh
# Build dist/tpi-proxy_<ver>_all.deb for Raspberry Pi OS (any Pi, 32- or 64-bit) and
# other Debian-based hosts. The proxy is pure Python, so one package fits every CPU
# and there is nothing to cross-compile. Needs only dpkg-deb; no root.
set -e
umask 022

VERSION=1.0.3
HERE=$(cd "$(dirname "$0")" && pwd)
SRC="$HERE/.."                 # tpi_proxy.py, the unit and the example conf live here
DEB="$HERE/dist/tpi-proxy_${VERSION}_all.deb"
mkdir -p "$HERE/dist"

D=$(mktemp -d)
trap 'rm -rf "$D"' EXIT
chmod 0755 "$D"
install -d -m0755 "$D/DEBIAN" "$D/usr/bin" "$D/etc" "$D/lib/systemd/system"

install -m0755 "$SRC/tpi_proxy.py" "$D/usr/bin/tpi_proxy.py"

# The unit, minus its by-hand install notes, with the packaged path.
sed -e '1,/^$/d' -e 's#/usr/local/bin/#/usr/bin/#' "$SRC/evl-tpi-proxy.service" \
	> "$D/lib/systemd/system/evl-tpi-proxy.service"
chmod 0644 "$D/lib/systemd/system/evl-tpi-proxy.service"

# The example conf with host and password blank, so nothing runs until they're set.
sed -e 's/^EVL_HOST=.*/EVL_HOST=/' -e 's/^EVL_PASS=.*/EVL_PASS=/' \
	"$SRC/tpi-proxy.conf.example" > "$D/etc/tpi-proxy.conf"
chmod 0600 "$D/etc/tpi-proxy.conf"

sed "s/@VERSION@/$VERSION/" "$HERE/control" > "$D/DEBIAN/control"
cp "$HERE/conffiles" "$D/DEBIAN/conffiles"
chmod 0644 "$D/DEBIAN/control" "$D/DEBIAN/conffiles"
install -m0755 "$HERE/postinst" "$HERE/prerm" "$HERE/postrm" "$D/DEBIAN/"

# xz: Ubuntu's dpkg-deb defaults to zstd, which Raspberry Pi OS Bullseye can't unpack.
dpkg-deb --root-owner-group -Zxz --build "$D" "$DEB"
