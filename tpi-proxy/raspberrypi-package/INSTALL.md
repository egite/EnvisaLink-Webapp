# Installing & upgrading on a Raspberry Pi

`dist/tpi-proxy_1.0.3_all.deb` installs the EnvisaLink TPI proxy as a systemd service
that starts at boot. It runs on Raspberry Pi OS Bullseye (Python 3.9, e.g. kernel
6.1.21-v7+ on a 32-bit Pi) and newer. The proxy is pure Python, so the same package
works on 32- and 64-bit Pis and other Debian-based hosts. Its only dependency is
`python3`.

There is no web page like the one in OpenWrt's LuCI: settings live in
`/etc/tpi-proxy.conf`.

## Install

Give the Pi a fixed IP address (a DHCP reservation), since clients connect to it by IP.
Copy the package over and install it:

```sh
scp dist/tpi-proxy_1.0.3_all.deb pi@PI:/tmp/
ssh pi@PI
sudo apt install /tmp/tpi-proxy_1.0.3_all.deb
```

Set `EVL_HOST`, `EVL_PASS` and `PANEL` (`honeywell` or `dsc`), then start it:

```sh
sudo nano /etc/tpi-proxy.conf
sudo systemctl restart evl-tpi-proxy
journalctl -u evl-tpi-proxy -f
```

The log should say `logged in to EnvisaLink`. Put comments on their own lines in the
config file, never after a value, and put single quotes around a password that contains
spaces or special characters.

## Moving from the OpenWrt router

The EnvisaLink accepts one connection, so the router's proxy and the Pi's can't both be
connected to it. To switch without guessing:

1. **Try the Pi behind the router.** Set `EVL_HOST` on the Pi to the *router's* IP.
   The router's proxy looks like an EnvisaLink, so the Pi connects as one more client
   and nothing else is disturbed. Point one client at the Pi and check it works.
2. **Stop the router's proxy:** untick **Enabled** under **Services → Envisalink**,
   Save & Apply, then **Stop**. Or over SSH:
   `/etc/init.d/evl-tpi-proxy stop; /etc/init.d/evl-tpi-proxy disable`
3. **Point the Pi at the EnvisaLink:** set `EVL_HOST` to the EnvisaLink's own IP and
   `sudo systemctl restart evl-tpi-proxy`.
4. **Point every client at the Pi's IP**, port 4025, same password.

To go back, stop the Pi's proxy (`sudo systemctl disable --now evl-tpi-proxy`), start the
router's, and point the clients at the router again.

## Upgrade, remove

Install the newer `.deb` the same way; the service restarts and your settings stay. If
apt says the config file has changed, keep your version (the default).

```sh
sudo apt remove tpi-proxy    # keeps /etc/tpi-proxy.conf
sudo apt purge tpi-proxy     # deletes it too
```

## Troubleshooting

- **`--evl-host and --evl-pass are required`**: set them in `/etc/tpi-proxy.conf`, then
  restart the service.
- **`EVL rejected password`**: wrong password, or quotes missing around special characters.
- **`EVL closed during login`, or no login**: something else holds the EnvisaLink's one
  connection (usually the router's proxy), or `PANEL` is wrong.
- **`address already in use`**: another program on the Pi uses port 4025; change
  `LISTEN_PORT`.

## Rebuild

Bump `VERSION` in `build-deb.sh` and run it. It needs only `dpkg-deb` and runs on any
Debian or Ubuntu machine.
