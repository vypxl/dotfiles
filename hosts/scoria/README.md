# HTTPS from home via Scoria

Keep the same DNS-only Tailscale addresses at home and away. Reserve
`192.168.0.100` for Scoria. UniFi has one IPv4 static route.

| Name | Destination | Next hop | Distance |
| --- | --- | --- | --- |
| Tailscale | `100.64.0.0/10` | `192.168.0.100` | 1 |

The main LAN (`192.168.0.0/24`) and UniFi WireGuard clients (`192.168.2.0/24`)
can use TCP 443 on Scoria (`100.87.117.101`) and Armada (`100.84.148.86`).
Scoria drops other traffic arriving from UniFi for this range. If an ISP
or VPN needs the same address space, replace the /10 with the two /32s.
This grants network access to **every** HTTPS virtual host there, including
admin UIs. Keep app authentication on.
Devices in either range share this access. Isolate untrusted devices on a
separate VLAN.

Scoria accepts its own HTTPS traffic locally. For Armada, it forwards through
`tailscale0` with source NAT. The [Tailscale policy](../../terraform/tailscale)
allows `tag:scoria` to reach `tag:armada` on TCP 443. No LAN prefix is advertised
to Tailscale. Native Tailscale clients continue to use their own identity.

## Install or update

On Scoria, from this directory, with Docker and Tailscale running, check
that `sysctl net.ipv4.ip_forward` reports 1 and the LAN interface is
`enp2s0`. Install the guard **before** adding the UniFi route.

```sh
sudo nft -c -f lan.nft
sudo install -m 0644 lan.nft /etc/scoria-lan.nft
sudo install -m 0644 scoria-lan.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now scoria-lan.service
sudo systemctl reload scoria-lan.service
sudo nft list table ip scoria_lan
sudo nft list table inet scoria_edge
```

Test from a LAN device without Tailscale. Open `https://auth.meyleh.me`
and check that the masquerade counter increments. A managed device with
Tailscale active may go directly to Armada and skip this gateway.

To retire LAN routing, remove the UniFi route first. Remove the Scoria
grant and adjust its tests in Terraform. Leave the firewall service running
to keep the inbound filter active.

## Internet exposure

The `scoria_edge` table drops new inbound traffic by default before Docker
rewrites destinations. Loopback, Docker bridges and native Tailscale use
their own access controls. Replies and network control traffic are allowed.
Keep Scoria's LAN address reserved. Update `lan.nft` before changing the
Ethernet interface, gateway, addresses or trusted prefixes.

- On the LAN IP, main LAN and UniFi WireGuard clients can use SSH (TCP 22),
  Syncthing (TCP/UDP 22000) and Tailscale transport (UDP 41641). Local IPv6
  clients can use the same services. Discovery stays on the LAN (UDP 1900,
  5353 and 21027). Thread devices can use mDNS.
- The `scoria_lan` table limits routed Tailscale traffic to HTTPS on the
  two destinations above. The native tailnet policy allows the owner
  SSH and HTTPS on Scoria.
- Home Assistant, Matter and Syncthing use host networking. Traefik can
  reach Home Assistant (8123) and the Syncthing GUI (8384) internally.
  Direct LAN access to these ports, Coolify (8000/6001/6002), Matter
  (5580), MQTT (1883/9001), go2rtc and NFS/RPC is blocked. The NFS server,
  rpcbind service and rpcbind socket are also disabled on Scoria.
- Home Assistant connects to Matter and MQTT over loopback. Mosquitto
  allows anonymous clients. Before reconnecting an external MQTT device,
  configure authentication and restrict access to that client.
- In Coolify, leave AIOStreams, NZBGet and Transmission without host port
  mappings. Sonarr and Radarr use `nzbget:6789` and `transmission:9091`
  on the shared Docker network. Inbound Transmission peer port 51413 is
  unpublished. Transmission port forwarding and Syncthing NAT traversal
  are disabled.

Keep untrusted devices off the main LAN. Tailscale may use outbound
connections or relays.

- In UniFi, remove WAN forwards and DNAT to `192.168.0.100`, including any
  rules with a different external port. Remove IPv6 inbound allow rules for
  Scoria, leave return traffic enabled and disable UPnP.
- If the upstream router is doing NAT, check its port forwards, exposed
  host/DMZ and UPnP too. Keep UDP 51820 going to **UniFi** for WireGuard.
  Verify the VPN from mobile data before removing an upstream DMZ setting.
- Scoria and the Oracle x86 host have `wg-quick@wg0` disabled. Nginx on the
  x86 host was a second relay and is disabled too. Keep both off. The VM
  and its SSH access remain available. The retired relay rules are absent
  from the [OCI firewall](../../terraform/firewall.tf).

## Coolify

Use [Coolify](https://coolify.meyleh.me) and [Homepage](https://media.meyleh.me).
Cloudflare aliases are in `terraform/cloudflare/dns.tf`. The other names are
`aios`, `books`, `ha`, `jellyfin`, `kopia`, `nzbget`, `prowlarr`, `radarr`,
`seafile`, `sonarr`, `speedtest`, `syncthing` and `transmission` under `meyleh.me`.
Kopia was stopped at migration. Its certificate is requested when the route starts.

Coolify stores the application domains, Compose definitions and environment
settings on Scoria. Back up its database before editing. The
[proxy Compose file](proxy/docker-compose.yml) mirrors the saved proxy
configuration. Save changes through Coolify so a restart keeps them.

- Traefik publishes HTTPS only on Scoria's Tailscale IPv4. Check that address
  exists before starting the proxy, and update the binding if Scoria is replaced.
- Coolify generates routes using the `letsencrypt` resolver. It uses DNS-01
  with the dedicated `scoria_dns_token` from the ignored Terraform secrets file.
  Install that value as root-owned `/etc/coolify/cloudflare-dns-token` with
  mode 0600 and recreate the proxy after rotation. Terraform manages DNS only.
- Keep `/data/coolify/proxy/acme-meyleh.json` private and persistent.
  The home resolver intercepts DNS requests, so the proxy waits 30 seconds
  for Cloudflare before Let's Encrypt checks the challenge.
- Sonarr, Radarr and Prowlarr trust forwarded headers only from Traefik's
  addresses on their two Docker networks. If a redeploy changes those addresses,
  update the three `__SERVER__TRUSTEDNETWORKS` entries in Coolify and check
  that login redirects stay on HTTPS.
