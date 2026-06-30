resource "signalfx_list_chart" "top_talkers_by_bytes" {
  name                = "Top talkers by bytes"
  description         = "Restored bounded generic top-talker bytes metric using only agilent.network.* MTS."
  time_range          = var.chart_time_range_seconds
  color_by            = "Metric"
  max_delay           = 120
  disable_sampling    = true
  hide_missing_values = true
  sort_by             = "-value"
  max_precision       = 2

  program_text = <<-EOF2
    A = data('${local.metrics.top_talker_bytes}', filter=${local.common_filter}, rollup='sum', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'link.name', 'qos.class', 'app.name', 'client.ip', 'server.ip', 'server.port', 'network.transport', 'top_talker.rank']).publish(label='Top talker bytes')
  EOF2

  legend_options_fields {
    property = "site.name"
    enabled = true
  }
  legend_options_fields {
    property = "link.name"
    enabled = true
  }
  legend_options_fields {
    property = "qos.class"
    enabled = true
  }
  legend_options_fields {
    property = "app.name"
    enabled = true
  }
  legend_options_fields {
    property = "client.ip"
    enabled = true
  }
  legend_options_fields {
    property = "server.ip"
    enabled = true
  }
  legend_options_fields {
    property = "top_talker.rank"
    enabled = true
  }
  legend_options_fields {
    property = "sf_originatingMetric"
    enabled = false
  }
  viz_options {
    label = "Top talker bytes"
    value_unit = "Byte"
  }
}

resource "signalfx_time_chart" "top_talker_bps_trend" {
  name              = "Top talker bandwidth trend"
  description       = "Restored bounded generic top-talker bandwidth metric using only agilent.network.* MTS."
  time_range        = var.chart_time_range_seconds
  plot_type         = "AreaChart"
  color_by          = "Metric"
  max_delay         = 120
  disable_sampling  = true
  axes_include_zero = true

  program_text = <<-EOF2
    A = data('${local.metrics.top_talker_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'link.name', 'qos.class', 'app.name', 'client.ip', 'server.ip', 'server.port']).publish(label='Top talker bps')
  EOF2

  axis_left {
    label     = "Bits/sec"
    min_value = 0
  }
  viz_options {
    label      = "Top talker bps"
    axis       = "left"
    value_unit = "Bit"
  }
}

resource "signalfx_time_chart" "top_qos_app" {
  name               = "Top talkers by site / QoS / app"
  description        = "Bounded top-talker bandwidth by stable dimensions. This is the main customer-facing top-talkers chart."
  time_range         = var.chart_time_range_seconds
  plot_type          = "AreaChart"
  color_by           = "Metric"
  max_delay          = 120
  disable_sampling   = true
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('${local.metrics.qos_app_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'qos.class', 'app.name']).publish(label='Top QoS/app bps')
  EOF2

  axis_left {
    label = "Bits/sec"
    min_value = 0
  }
  viz_options {
    label = "Top QoS/app bps"
    axis = "left"
    value_unit = "Bit"
  }
}

resource "signalfx_list_chart" "top_clients_by_qos" {
  name                = "Top clients by QoS class"
  description         = "Bounded client view derived at ingest. Keep this for troubleshooting, not broad executive views."
  time_range          = var.chart_time_range_seconds
  color_by            = "Metric"
  max_delay           = 120
  disable_sampling    = true
  hide_missing_values = true
  sort_by             = "-value"
  max_precision       = 2

  program_text = <<-EOF2
    A = data('${local.metrics.client_qos_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'qos.class', 'app.name', 'client.ip']).publish(label='Client QoS bps')
  EOF2

  legend_options_fields {
    property = "site.name"
    enabled = true
  }
  legend_options_fields {
    property = "qos.class"
    enabled = true
  }
  legend_options_fields {
    property = "app.name"
    enabled = true
  }
  legend_options_fields {
    property = "client.ip"
    enabled = true
  }
  legend_options_fields {
    property = "sf_originatingMetric"
    enabled = false
  }
  viz_options {
    label = "Client QoS bps"
    value_unit = "Bit"
  }
}


resource "signalfx_list_chart" "top_client_conversations_by_bytes" {
  name                = "Top client conversations by bytes"
  description         = "Bounded top-N client conversation metric. Keeps IP/conversation IDs out of metric dimensions while surfacing who is driving bandwidth. Full conversation context is carried by outlier events and sampled traces."
  time_range          = var.chart_time_range_seconds
  color_by            = "Metric"
  max_delay           = 120
  disable_sampling    = true
  hide_missing_values = true
  sort_by             = "-value"
  max_precision       = 2

  program_text = <<-EOF2
    A = data('${local.metrics.client_conversation_bytes}', filter=${local.common_filter}, rollup='sum', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'link.name', 'qos.class', 'app.name', 'client.community', 'server.community', 'server.port', 'network.transport', 'top_talker.rank']).publish(label='Client conversation bytes')
  EOF2

  legend_options_fields {
    property = "site.name"
    enabled  = true
  }
  legend_options_fields {
    property = "link.name"
    enabled  = true
  }
  legend_options_fields {
    property = "qos.class"
    enabled  = true
  }
  legend_options_fields {
    property = "app.name"
    enabled  = true
  }
  legend_options_fields {
    property = "client.community"
    enabled  = true
  }
  legend_options_fields {
    property = "server.community"
    enabled  = true
  }
  legend_options_fields {
    property = "server.port"
    enabled  = true
  }
  legend_options_fields {
    property = "network.transport"
    enabled  = true
  }
  legend_options_fields {
    property = "top_talker.rank"
    enabled  = true
  }
  legend_options_fields {
    property = "sf_originatingMetric"
    enabled  = false
  }
  viz_options {
    label      = "Client conversation bytes"
    value_unit = "Byte"
  }
}

resource "signalfx_time_chart" "client_conversation_bps_trend" {
  name              = "Client conversation bandwidth trend"
  description       = "Bounded top-N client conversation bandwidth over time using safe dimensions only."
  time_range        = var.chart_time_range_seconds
  plot_type         = "AreaChart"
  color_by          = "Metric"
  max_delay         = 120
  disable_sampling  = true
  axes_include_zero = true

  program_text = <<-EOF2
    A = data('${local.metrics.client_conversation_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'link.name', 'qos.class', 'app.name', 'client.community', 'server.community', 'server.port']).publish(label='Client conversation bps')
  EOF2

  axis_left {
    label     = "Bits/sec"
    min_value = 0
  }
  viz_options {
    label      = "Client conversation bps"
    axis       = "left"
    value_unit = "Bit"
  }
}

resource "signalfx_list_chart" "top_server_ports_by_qos" {
  name                = "Top server ports by QoS class"
  description         = "Shows service/port concentration by site, QoS class, and application."
  time_range          = var.chart_time_range_seconds
  color_by            = "Metric"
  max_delay           = 120
  disable_sampling    = true
  hide_missing_values = true
  sort_by             = "-value"
  max_precision       = 2

  program_text = <<-EOF2
    A = data('${local.metrics.server_port_qos_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'qos.class', 'app.name', 'server.port']).publish(label='Server port QoS bps')
  EOF2

  legend_options_fields {
    property = "site.name"
    enabled = true
  }
  legend_options_fields {
    property = "qos.class"
    enabled = true
  }
  legend_options_fields {
    property = "app.name"
    enabled = true
  }
  legend_options_fields {
    property = "server.port"
    enabled = true
  }
  legend_options_fields {
    property = "sf_originatingMetric"
    enabled = false
  }
  viz_options {
    label = "Server port QoS bps"
    value_unit = "Bit"
  }
}

resource "signalfx_list_chart" "trace_samples" {
  name                = "Conversation trace samples"
  description         = "Bounded trace-sample metric. Use conversation.id, trace.id, site.name, app.name, and QoS class to pivot into APM traces."
  time_range          = var.chart_time_range_seconds
  color_by            = "Metric"
  max_delay           = 120
  disable_sampling    = true
  hide_missing_values = true
  sort_by             = "-value"
  max_precision       = 2

  program_text = <<-EOF2
    A = data('${local.metrics.conversation_sample}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).max(by=['site.name', 'qos.class', 'app.name', 'agilent.network.conversation.id', 'conversation.name', 'trace.id']).publish(label='Trace sample bps')
  EOF2

  legend_options_fields {
    property = "site.name"
    enabled = true
  }
  legend_options_fields {
    property = "qos.class"
    enabled = true
  }
  legend_options_fields {
    property = "app.name"
    enabled = true
  }
  legend_options_fields {
    property = "agilent.network.conversation.id"
    enabled = true
  }
  legend_options_fields {
    property = "conversation.name"
    enabled = true
  }
  legend_options_fields {
    property = "trace.id"
    enabled = true
  }
  legend_options_fields {
    property = "sf_originatingMetric"
    enabled = false
  }
  viz_options {
    label = "Trace sample bps"
    value_unit = "Bit"
  }
}

resource "signalfx_time_chart" "community_dependencies" {
  name               = "Community dependency bandwidth"
  description        = "Aspirational dependency view derived from span/flow attributes: client community to server community by app and QoS."
  time_range         = var.chart_time_range_seconds
  plot_type          = "AreaChart"
  color_by           = "Metric"
  max_delay          = 120
  disable_sampling   = true
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('${local.metrics.community_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'qos.class', 'client.community', 'server.community', 'app.name']).publish(label='Community dependency bps')
  EOF2

  axis_left {
    label = "Bits/sec"
    min_value = 0
  }
  viz_options {
    label = "Community dependency bps"
    axis = "left"
    value_unit = "Bit"
  }
}
