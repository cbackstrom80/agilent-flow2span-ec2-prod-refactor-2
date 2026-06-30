resource "signalfx_dashboard" "site_link_qos" {
  name              = "Agilent Network - Site and Link QoS"
  description       = "Production dashboard for link speed, site utilization, and QoS-class bandwidth using agilent.network.* metrics emitted at ingest."
  dashboard_group   = signalfx_dashboard_group.network_poc.id
  time_range        = var.time_range
  charts_resolution = var.dashboard_resolution
  tags              = local.dashboard_tags

  variable {
    property = var.environment_dimension
    alias = "environment"
    values = [var.deployment_environment]
    value_required = true
  }
  variable {
    property = "site.name"
    alias = "site"
    replace_only = true
  }
  variable {
    property = "link.name"
    alias = "link"
    replace_only = true
  }
  variable {
    property = "qos.class"
    alias = "qos"
    replace_only = true
  }

  chart {
    chart_id = signalfx_time_chart.site_qos_bandwidth.id
    row = 0
    column = 0
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.site_qos_utilization.id
    row = 0
    column = 6
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_list_chart.site_qos_now.id
    row = 2
    column = 0
    width = 5
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.link_speed.id
    row = 2
    column = 5
    width = 7
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.link_qos_bandwidth.id
    row = 4
    column = 0
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.link_qos_utilization.id
    row = 4
    column = 6
    width = 6
    height = 2
  }
}

resource "signalfx_dashboard" "top_talker_traces" {
  name              = "Agilent Network - Top Talkers and Trace Drilldown"
  description       = "Top talkers by QoS/app plus bounded trace samples for APM drilldown."
  dashboard_group   = signalfx_dashboard_group.network_poc.id
  time_range        = var.time_range
  charts_resolution = var.dashboard_resolution
  tags              = local.dashboard_tags

  variable {
    property = var.environment_dimension
    alias = "environment"
    values = [var.deployment_environment]
    value_required = true
  }
  variable {
    property = "site.name"
    alias = "site"
    replace_only = true
  }
  variable {
    property = "qos.class"
    alias = "qos"
    replace_only = true
  }
  variable {
    property = "app.name"
    alias = "app"
    replace_only = true
  }
  variable {
    property = "conversation.id"
    alias = "conversation"
    replace_only = true
  }

  chart {
    chart_id = signalfx_list_chart.top_talkers_by_bytes.id
    row = 0
    column = 0
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.top_talker_bps_trend.id
    row = 0
    column = 6
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.top_qos_app.id
    row = 2
    column = 0
    width = 12
    height = 2
  }
  chart {
    chart_id = signalfx_list_chart.top_clients_by_qos.id
    row = 4
    column = 0
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_list_chart.top_server_ports_by_qos.id
    row = 4
    column = 6
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_list_chart.top_client_conversations_by_bytes.id
    row = 6
    column = 0
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.client_conversation_bps_trend.id
    row = 6
    column = 6
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_list_chart.trace_samples.id
    row = 8
    column = 0
    width = 12
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.community_dependencies.id
    row = 10
    column = 0
    width = 12
    height = 2
  }
}

resource "signalfx_dashboard" "production_health_budget" {
  name              = "Agilent Network - Production Health and MTS Budget"
  description       = "Collector health, trace export, observed site count, and active MTS proxy against the 1.25M MTS budget."
  dashboard_group   = signalfx_dashboard_group.network_poc.id
  time_range        = var.time_range
  charts_resolution = var.dashboard_resolution
  tags              = local.dashboard_tags

  variable {
    property = var.environment_dimension
    alias = "environment"
    values = [var.deployment_environment]
    value_required = true
  }

  chart {
    chart_id = signalfx_single_value_chart.sites_observed.id
    row = 0
    column = 0
    width = 3
    height = 2
  }
  chart {
    chart_id = signalfx_single_value_chart.active_network_mts_proxy.id
    row = 0
    column = 3
    width = 3
    height = 2
  }
  chart {
    chart_id = signalfx_single_value_chart.mts_budget.id
    row = 0
    column = 6
    width = 3
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.collector_export_points.id
    row = 2
    column = 0
    width = 6
    height = 2
  }
  chart {
    chart_id = signalfx_time_chart.collector_trace_export.id
    row = 2
    column = 6
    width = 6
    height = 2
  }
}
