output "dashboard_group_id" {
  value = signalfx_dashboard_group.network_poc.id
}

output "site_link_qos_dashboard_url" {
  value = signalfx_dashboard.site_link_qos.url
}

output "top_talker_trace_dashboard_url" {
  value = signalfx_dashboard.top_talker_traces.url
}

output "production_health_budget_dashboard_url" {
  value = signalfx_dashboard.production_health_budget.url
}
