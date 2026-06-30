locals {
  dashboard_tags = distinct(concat(var.global_tags, [var.deployment_environment]))
  common_filter  = "filter('${var.environment_dimension}', '${var.deployment_environment}')"

  apm_trace_search_url = var.apm_trace_search_url_template != "" ? var.apm_trace_search_url_template : "${var.splunk_app_url}/#/apm/traces?query=agilent.network.conversation.id:$${conversation_id} site.name:$${site_name} qos.class:$${qos_class}&startTime=$${start_time}&endTime=$${end_time}"
  apm_trace_id_url     = "${var.splunk_app_url}/#/apm/traces/$${trace_id}?startTime=$${start_time}&endTime=$${end_time}"

  metrics = {
    site_qos_bps          = "agilent.network.site.qos.bits_per_second"
    site_qos_util         = "agilent.network.site.qos.utilization_percent"
    site_capacity         = "agilent.network.site.capacity_bits_per_second"
    link_qos_bps          = "agilent.network.link.qos.bits_per_second"
    link_qos_util         = "agilent.network.link.qos.utilization_percent"
    link_capacity         = "agilent.network.link.capacity_bits_per_second"
    top_talker_bps        = "agilent.network.top_talker.bits_per_second"
    top_talker_bytes      = "agilent.network.top_talker.bytes"
    top_talker_packets    = "agilent.network.top_talker.packets"
    top_talker_util       = "agilent.network.top_talker.utilization_percent"
    qos_app_bps           = "agilent.network.top_talker.qos_app.bits_per_second"
    client_qos_bps        = "agilent.network.top_talker.client_qos.bits_per_second"
    client_conversation_bps   = "agilent.network.top_talker.client_conversation.bits_per_second"
    client_conversation_bytes = "agilent.network.top_talker.client_conversation.bytes"
    server_port_qos_bps   = "agilent.network.top_talker.server_port_qos.bits_per_second"
    community_bps         = "agilent.network.top_talker.community_dependency.bits_per_second"
    conversation_sample   = "agilent.network.conversation.sample.bits_per_second"
    conversation_bytes    = "agilent.network.conversation.sample.bytes"
  }
}
