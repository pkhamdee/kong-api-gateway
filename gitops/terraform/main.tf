# Kong configuration as code. Atlantis runs `plan` on PR and `apply` on merge, talking to the
# control plane Admin API. This is the GitLab -> Atlantis -> Admin-API flow from the diagram.
terraform {
  required_version = ">= 1.6"
  required_providers {
    kong = {
      source  = "philips-labs/kong"
      version = "~> 6.0"
    }
  }
}

provider "kong" {
  # Point at the control plane Admin API (port-forward, internal LB, or in-cluster Atlantis).
  kong_admin_uri = var.kong_admin_uri
}

resource "kong_service" "httpbin" {
  name = "httpbin"
  url  = var.httpbin_upstream
}

resource "kong_route" "httpbin" {
  name       = "httpbin-route"
  protocols  = ["http", "https"]
  paths      = ["/httpbin"]
  strip_path = true
  service_id = kong_service.httpbin.id
}

# Enforce a rate limit, declaratively.
resource "kong_plugin" "rate_limiting" {
  name       = "rate-limiting"
  service_id = kong_service.httpbin.id
  config_json = jsonencode({
    minute = 60
    policy = "local"
  })
}

# Require an API key.
resource "kong_plugin" "key_auth" {
  name       = "key-auth"
  service_id = kong_service.httpbin.id
}

# Expose Prometheus metrics cluster-wide.
resource "kong_plugin" "prometheus" {
  name = "prometheus"
}
