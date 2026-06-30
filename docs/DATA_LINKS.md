# Data links

Terraform creates these data links when `enable_trace_data_links = true`:

```text
agilent.network.conversation.id -> APM trace search
trace.id -> exact APM trace URL template
site.name -> site/link QoS dashboard
qos.class -> top talker and trace drilldown dashboard
```

The default URL base is:

```text
https://app.us1.signalfx.com
```

Override it with:

```bash
export TF_VAR_splunk_app_url='https://app.us0.signalfx.com'
```

or in Terraform:

```hcl
splunk_app_url = "https://app.us1.signalfx.com"
```

The conversation trace-sample metric carries both `trace.id` and `agilent.network.conversation.id`, so a chart row can pivot into the corresponding APM trace search.
