# UniFi updates the existing A record when the WAN address changes.
data "cloudflare_dns_record" "wan" {
  zone_id = data.cloudflare_zone.meyleh.id
  filter = {
    name = { exact = "lab.meyleh.me" }
    type = "A"
  }
}

resource "cloudflare_dns_record" "lab" {
  zone_id = data.cloudflare_zone.meyleh.id
  name    = "lab.meyleh.me"
  type    = "A"
  content = data.cloudflare_dns_record.wan.content
  proxied = false
  ttl     = 1

  lifecycle {
    ignore_changes  = [content]
    prevent_destroy = true
  }
}

resource "cloudflare_dns_record" "vpn" {
  zone_id = data.cloudflare_zone.meyleh.id
  name    = "vpn.meyleh.me"
  type    = "CNAME"
  content = cloudflare_dns_record.lab.name
  proxied = false
  ttl     = 1
}

# Keep these pinned to the enrolled machines. Verify the addresses again
# after replacing a node. Armada's ingress currently only serves IPv4.
resource "cloudflare_dns_record" "tailnet" {
  for_each = {
    armada = "100.84.148.86"
    scoria = "100.87.117.101"
  }

  zone_id = data.cloudflare_zone.meyleh.id
  name    = "${each.key}.meyleh.me"
  type    = "A"
  content = each.value
  proxied = false
  ttl     = 1
}

resource "cloudflare_dns_record" "armada_private" {
  for_each = toset(["auth", "docs", "home", "keel", "mc"])

  zone_id = data.cloudflare_zone.meyleh.id
  name    = "${each.key}.meyleh.me"
  type    = "CNAME"
  content = cloudflare_dns_record.tailnet["armada"].name
  proxied = false
  ttl     = 1
}

resource "cloudflare_dns_record" "scoria_private" {
  for_each = toset([
    "aios", "books", "coolify", "ha", "jellyfin", "kopia", "media", "nzbget",
    "prowlarr", "radarr", "seafile", "sonarr", "speedtest", "syncthing", "transmission",
  ])

  zone_id = data.cloudflare_zone.meyleh.id
  name    = "${each.key}.meyleh.me"
  type    = "CNAME"
  content = cloudflare_dns_record.tailnet["scoria"].name
  proxied = false
  ttl     = 1
}

