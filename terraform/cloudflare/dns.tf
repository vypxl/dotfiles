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

