resource "signalfx_data_link" "conversation_to_apm" {
  count                = var.enable_trace_data_links ? 1 : 0
  context_dashboard_id = signalfx_dashboard.top_talker_traces.id
  property_name        = "agilent.network.conversation.id"

  target_external_url {
    name                = "Open APM trace search for conversation"
    url                 = local.apm_trace_search_url
    time_format         = "ISO8601"
    minimum_time_window = 3600000
    property_key_mapping = {
      conversation_id = "agilent.network.conversation.id"
      trace_id        = "trace.id"
      site_name       = "site.name"
      qos_class       = "qos.class"
      app_name        = "app.name"
      link_name       = "link.name"
    }
  }
}

resource "signalfx_data_link" "trace_id_to_apm" {
  count                = var.enable_trace_data_links ? 1 : 0
  context_dashboard_id = signalfx_dashboard.top_talker_traces.id
  property_name        = "trace.id"

  target_external_url {
    name                = "Open exact APM trace"
    url                 = local.apm_trace_id_url
    time_format         = "ISO8601"
    minimum_time_window = 3600000
    property_key_mapping = {
      trace_id = "trace.id"
    }
  }
}

resource "signalfx_data_link" "site_to_network_dashboard" {
  count         = var.enable_trace_data_links ? 1 : 0
  property_name = "site.name"

  target_signalfx_dashboard {
    is_default         = false
    name               = "Open site/link QoS dashboard"
    dashboard_group_id = signalfx_dashboard_group.network_poc.id
    dashboard_id       = signalfx_dashboard.site_link_qos.id
  }
}

resource "signalfx_data_link" "qos_to_top_talkers" {
  count         = var.enable_trace_data_links ? 1 : 0
  property_name = "qos.class"

  target_signalfx_dashboard {
    is_default         = false
    name               = "Open top talkers and trace drilldown"
    dashboard_group_id = signalfx_dashboard_group.network_poc.id
    dashboard_id       = signalfx_dashboard.top_talker_traces.id
  }
}
