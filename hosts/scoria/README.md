# HTTPS from home via Scoria

Keep the same DNS-only Tailscale addresses at home and away. Reserve
`192.168.0.100` for Scoria. Configure two IPv4 static routes on UniFi.

| Name | Destination | Next hop | Distance |
| --- | --- | --- | --- |
| Scoria | `100.87.117.101/32` | `192.168.0.100` | 1 |
| Armada | `100.84.148.86/32` | `192.168.0.100` | 1 |

The main LAN (`192.168.0.0/24`) and UniFi WireGuard clients (`192.168.2.0/24`)
can use TCP 443 on both addresses. This grants network access to **every**
HTTPS virtual host there, including admin UIs. Keep app authentication on.
Devices in either range share this access. Isolate untrusted devices on a
separate VLAN. The rules leave access to Scoria's ordinary LAN IP unchanged.

Scoria accepts its own HTTPS traffic locally. For Armada, it forwards through
`tailscale0` with source NAT. The [Tailscale policy](../../terraform/tailscale)
allows `tag:scoria` to reach `tag:armada` on TCP 443. No LAN prefix is advertised
to Tailscale. Native Tailscale clients continue to use their own identity.

## Install or update

On Scoria, from this directory, with Docker and Tailscale running, check
that `sysctl net.ipv4.ip_forward` reports 1 and the LAN interface is
`enp2s0`. Install the guard **before** adding the UniFi routes.

```sh
sudo nft -c -f lan.nft
sudo install -m 0644 lan.nft /etc/scoria-lan.nft
sudo install -m 0644 scoria-lan.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now scoria-lan.service
sudo systemctl reload scoria-lan.service
sudo nft list table ip scoria_lan
```

Test from a LAN device without Tailscale. Open `https://auth.meyleh.me`
and check that the masquerade counter increments. A managed device with
Tailscale active may go directly to Armada and skip this gateway.

To retire the gateway, remove both UniFi routes first. Remove the Scoria
grant and adjust its tests in Terraform. Then disable the service and
remove only its table with `sudo nft destroy table ip scoria_lan`.
