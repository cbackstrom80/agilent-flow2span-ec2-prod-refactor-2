#!/usr/bin/env python3
from pathlib import Path
import yaml
p = Path(__file__).resolve().parents[1] / 'apm_metricsets' / 'required_tms_mms.yaml'
plan = yaml.safe_load(p.read_text())
print('\nRequired Splunk APM TMS/MMS activation plan')
print('=' * 52)
print(f"Service: {plan['service_name']}\n")
print('TMS span tags to index:')
for item in plan['required_tms']['service_scoped']:
    print(f"  - {item['tag']}: {item['reason']}")
print('\nMMS to create:')
for m in plan['required_mms']:
    print(f"  - {m['id']}: {', '.join(m['dimensions'])}")
print('\nActivate from Settings > APM & RUM MetricSets after traces are visible.')
