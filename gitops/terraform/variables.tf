variable "kong_admin_uri" {
  description = "Kong control plane Admin API URL"
  type        = string
  default     = "http://localhost:8001"
}

variable "httpbin_upstream" {
  description = "Upstream URL for the sample httpbin service"
  type        = string
  default     = "http://httpbin.kong-apps.svc.cluster.local:80"
}
