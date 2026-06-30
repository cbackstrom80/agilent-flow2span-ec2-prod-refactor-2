resource "signalfx_single_value_chart" "sites_observed" {
  name                    = "Sites observed"
  description             = "Current count of active site.name values in agilent.network site QoS metrics."
  color_by                = "Metric"
  max_delay               = 120
  max_precision           = 0
  secondary_visualization = "None"
  show_spark_line         = false

  program_text = <<-EOF2
    A = data('${local.metrics.site_qos_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).count(by=['site.name']).count().publish(label='Sites observed')
  EOF2

  viz_options {
    label = "Sites observed"
  }
}

resource "signalfx_single_value_chart" "active_network_mts_proxy" {
  name                    = "Active agilent.network MTS proxy"
  description             = "Approximate active MTS count across the primary Production metrics. Compare against the 1.25M MTS budget."
  color_by                = "Metric"
  max_delay               = 120
  max_precision           = 0
  secondary_visualization = "None"
  show_spark_line         = false

  program_text = <<-EOF2
    A = data('${local.metrics.site_qos_bps}', filter=${local.common_filter}, rollup='latest').count().sum()
    B = data('${local.metrics.link_qos_util}', filter=${local.common_filter}, rollup='latest').count().sum()
    C = data('${local.metrics.qos_app_bps}', filter=${local.common_filter}, rollup='latest').count().sum()
    D = data('${local.metrics.client_qos_bps}', filter=${local.common_filter}, rollup='latest').count().sum()
    (A+B+C+D).publish(label='Active MTS proxy')
  EOF2

  viz_options {
    label = "Active MTS proxy"
  }
}

resource "signalfx_time_chart" "collector_export_points" {
  name               = "Collector metric points sent"
  description        = "SignalFx exporter metric points sent by the EC2 production collector."
  time_range         = var.chart_time_range_seconds
  plot_type          = "LineChart"
  color_by           = "Metric"
  max_delay          = 120
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('otelcol_exporter_sent_metric_points_total', filter=filter('exporter', 'signalfx'), rollup='rate', extrapolation='last_value', maxExtrapolations=2).sum().publish(label='Metric points/sec')
  EOF2

  axis_left {
    label = "Datapoints/sec"
    min_value = 0
  }
  viz_options {
    label = "Metric points/sec"
    axis = "left"
  }
}

resource "signalfx_time_chart" "collector_trace_export" {
  name               = "Collector trace spans sent"
  description        = "Trace export rate for Flow2Span network conversations."
  time_range         = var.chart_time_range_seconds
  plot_type          = "LineChart"
  color_by           = "Metric"
  max_delay          = 120
  axes_include_zero  = true

  program_text = <<-EOF2
    A = data('otelcol_exporter_sent_spans_total', rollup='rate', extrapolation='last_value', maxExtrapolations=2).sum().publish(label='Spans/sec')
  EOF2

  axis_left {
    label = "Spans/sec"
    min_value = 0
  }
  viz_options {
    label = "Spans/sec"
    axis = "left"
  }
}

resource "signalfx_single_value_chart" "mts_budget" {
  name                    = "MTS budget"
  description             = "Static customer target budget for the scaled 75-site Production."
  color_by                = "Metric"
  max_precision           = 0
  secondary_visualization = "None"
  show_spark_line         = false

  program_text = <<-EOF2
    A = const(${var.mts_budget}).publish(label='MTS budget')
  EOF2

  viz_options {
    label = "MTS budget"
  }
}
