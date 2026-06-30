# Terraform single value chart time_range fix

The Splunk Terraform provider `signalfx_single_value_chart` resource does not accept `time_range` in provider v9.30.3.

This package removes `time_range = var.chart_time_range_seconds` from:

- `signalfx_single_value_chart.sites_observed`
- `signalfx_single_value_chart.active_network_mts_proxy`

Time range remains on time charts and dashboards.

Run from `terraform/`:

```bash
terraform validate
terraform plan
terraform apply
```
