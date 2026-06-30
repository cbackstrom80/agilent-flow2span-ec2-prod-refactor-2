resource "signalfx_dashboard_group" "network_poc" {
  name        = var.dashboard_group_name
  description = "Portable Agilent Network Flow2Span Production dashboards, detectors, and trace drilldowns."
}
