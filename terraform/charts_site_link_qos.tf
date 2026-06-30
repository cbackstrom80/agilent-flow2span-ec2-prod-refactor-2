resource "signalfx_time_chart" "site_qos_bandwidth" {
  name               = "Site bandwidth by QoS class"
  description        = "Site-level bandwidth, already aggregated at ingest by site.name and qos.class."
  time_range         = var.chart_time_range_seconds
  plot_type          = "AreaChart"
  color_by           = "Metric"
  max_delay          = 120
  disable_sampling   = true
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('${local.metrics.site_qos_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'qos.class']).publish(label='Site QoS bps')
  EOF2

  axis_left {
    label = "Bits/sec"
    min_value = 0
  }
  viz_options {
    label = "Site QoS bps"
    axis = "left"
    value_unit = "Bit"
  }
}

resource "signalfx_time_chart" "site_qos_utilization" {
  name               = "Site utilization by QoS class"
  description        = "QoS utilization by site using summed active link capacity as the site denominator."
  time_range         = var.chart_time_range_seconds
  plot_type          = "LineChart"
  color_by           = "Metric"
  max_delay          = 120
  disable_sampling   = true
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('${local.metrics.site_qos_util}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).max(by=['site.name', 'qos.class']).publish(label='Site QoS utilization')
  EOF2

  axis_left {
    label = "Utilization %"
    min_value = 0
    max_value = 100
    high_watermark = var.link_util_critical_threshold
  }
  viz_options {
    label = "Site QoS utilization"
    axis = "left"
    value_suffix = "%"
  }
}

resource "signalfx_list_chart" "site_qos_now" {
  name                = "Current site QoS table"
  description         = "Current site bandwidth and QoS class table for customer review."
  time_range          = var.chart_time_range_seconds
  color_by            = "Metric"
  max_delay           = 120
  disable_sampling    = true
  hide_missing_values = true
  sort_by             = "-value"
  max_precision       = 2

  program_text = <<-EOF2
    A = data('${local.metrics.site_qos_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'qos.class']).publish(label='Current site QoS bps')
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
    property = "sf_originatingMetric"
    enabled = false
  }
  viz_options {
    label = "Current site QoS bps"
    value_unit = "Bit"
  }
}

resource "signalfx_time_chart" "link_speed" {
  name               = "Link speed by site / link"
  description        = "Configured active link capacity emitted by the collector from link inventory."
  time_range         = var.chart_time_range_seconds
  plot_type          = "LineChart"
  color_by           = "Metric"
  max_delay          = 120
  disable_sampling   = true
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('${local.metrics.link_capacity}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).max(by=['site.name', 'link.name']).publish(label='Link speed')
  EOF2

  axis_left {
    label = "Bits/sec"
    min_value = 0
  }
  viz_options {
    label = "Link speed"
    axis = "left"
    value_unit = "Bit"
  }
}

resource "signalfx_time_chart" "link_qos_bandwidth" {
  name               = "Link bandwidth by QoS class"
  description        = "Link-level QoS bandwidth grouped by site, link, and QoS class."
  time_range         = var.chart_time_range_seconds
  plot_type          = "AreaChart"
  color_by           = "Metric"
  max_delay          = 120
  disable_sampling   = true
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('${local.metrics.link_qos_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'link.name', 'qos.class']).publish(label='Link QoS bps')
  EOF2

  axis_left {
    label = "Bits/sec"
    min_value = 0
  }
  viz_options {
    label = "Link QoS bps"
    axis = "left"
    value_unit = "Bit"
  }
}

resource "signalfx_time_chart" "link_qos_utilization" {
  name               = "Link utilization by QoS class"
  description        = "Primary alerting view: link utilization by QoS class."
  time_range         = var.chart_time_range_seconds
  plot_type          = "LineChart"
  color_by           = "Metric"
  max_delay          = 120
  disable_sampling   = true
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('${local.metrics.link_qos_util}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).max(by=['site.name', 'link.name', 'qos.class']).publish(label='Link QoS utilization')
  EOF2

  axis_left {
    label = "Utilization %"
    min_value = 0
    max_value = 100
    high_watermark = var.link_util_critical_threshold
  }
  viz_options {
    label = "Link QoS utilization"
    axis = "left"
    value_suffix = "%"
  }
}
