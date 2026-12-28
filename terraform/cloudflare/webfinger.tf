resource "cloudflare_workers_script" "webfinger" {
  account_id         = local.account_id
  script_name        = "meyleh-webfinger"
  main_module        = "webfinger.mjs"
  content            = file("${path.module}/webfinger.mjs")
  compatibility_date = "2026-12-28"

  observability = {
    enabled             = true
    redact_query_string = true # WebFinger requests contain email addresses.
    traces              = { enabled = true }
  }
}

resource "cloudflare_workers_script_subdomain" "webfinger" {
  account_id       = local.account_id
  script_name      = cloudflare_workers_script.webfinger.script_name
  enabled          = false
  previews_enabled = false
}

# The apex has no web origin. Cloudflare provisions DNS and TLS for it.
resource "cloudflare_workers_custom_domain" "webfinger" {
  account_id = local.account_id
  zone_id    = data.cloudflare_zone.meyleh.id
  hostname   = "meyleh.me"
  service    = cloudflare_workers_script.webfinger.script_name
}
