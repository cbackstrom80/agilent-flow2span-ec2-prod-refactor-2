resource "signalfx_detector" "link_qos_utilization" {
  count       = var.enable_detectors ? 1 : 0
  name        = "Agilent Network - High link QoS utilization"
  description = "High utilization by site, link, and QoS class from agilent.network.link.qos.utilization_percent."
  max_delay   = 120
  tags        = local.dashboard_tags

  program_text = <<-EOF2
    A = data('${local.metrics.link_qos_util}', filter=${local.common_filter}, rollup='latest', extrapolation='last_value', maxExtrapolations=2).max(by=['site.name', 'link.name', 'qos.class']).publish(label='Link QoS utilization')
    detect(when(A > threshold(${var.link_util_critical_threshold}), lasting='5m')).publish('Critical link QoS utilization')
    detect(when(A > threshold(${var.link_util_warning_threshold}), lasting='5m')).publish('Warning link QoS utilization')
  EOF2

  rule {
    detect_label  = "Critical link QoS utilization"
    severity      = "Critical"
    notifications = var.detector_notifications
  }

  rule {
    detect_label  = "Warning link QoS utilization"
    severity      = "Warning"
    notifications = var.detector_notifications
  }
}

resource "signalfx_detector" "no_network_data" {
  count       = var.enable_detectors ? 1 : 0
  name        = "Agilent Network - No network QoS data"
  description = "Triggers when the production collector stops emitting agilent.network site QoS metrics."
  max_delay   = 120
  tags        = local.dashboard_tags

  program_text = <<-EOF2
    A = data('${local.metrics.site_qos_bps}', filter=${local.common_filter}, rollup='latest', extrapolation='zero').count().publish(label='Network MTS count')
    detect(when(A < threshold(1), lasting='10m')).publish('No agilent.network data')
  EOF2

  rule {
    detect_label  = "No agilent.network data"
    severity      = "Critical"
    notifications = var.detector_notifications
  }
}
