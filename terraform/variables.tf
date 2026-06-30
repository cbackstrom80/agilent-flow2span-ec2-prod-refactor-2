variable "dashboard_group_name" {
  type    = string
  default = "Agilent Network Flow2Span Production"
}

variable "deployment_environment" {
  type    = string
  default = "AGILENT-NETWORK-PROD"
}

variable "environment_dimension" {
  type    = string
  default = "deployment.environment"
}

variable "time_range" {
  type    = string
  default = "-1h"
}

variable "chart_time_range_seconds" {
  type    = number
  default = 3600
}

variable "enable_detectors" {
  type    = bool
  default = false
}

variable "detector_notifications" {
  type    = list(string)
  default = []
}

variable "link_util_warning_threshold" {
  type    = number
  default = 80
}

variable "link_util_critical_threshold" {
  type    = number
  default = 90
}

variable "mts_budget" {
  type    = number
  default = 1250000
}

variable "target_sites" {
  type    = number
  default = 75
}

variable "splunk_app_url" {
  description = "Splunk Observability app URL for data links, for example https://app.us1.signalfx.com."
  type        = string
  default     = "https://app.us1.signalfx.com"
}

variable "dashboard_resolution" {
  type    = string
  default = "default"
}

variable "global_tags" {
  type    = list(string)
  default = ["managed-by-terraform", "splunk-network", "flow2span", "netflow", "poc"]
}

variable "enable_trace_data_links" {
  description = "Create dashboard-scoped data links from network metric dimensions to APM trace search."
  type        = bool
  default     = true
}

variable "apm_trace_search_url_template" {
  description = "Optional override URL template for APM trace search. Leave empty to use the built-in Splunk Observability app URL template."
  type        = string
  default     = ""
}






