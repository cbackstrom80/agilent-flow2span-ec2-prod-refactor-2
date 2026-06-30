# Production validation

## EC2 service

```bash
sudo systemctl status agilent-flow2span-otelcol.service --no-pager
sudo journalctl -u agilent-flow2span-otelcol.service -n 200 --no-pager
sudo ss -lunpt | egrep ':2055|:4739|:6343|:4317|:4318|:8888|:8889'
```

## EC2 preflight

```bash
./scripts/ec2_preflight.sh config/agilent-flow2span-production.yaml
```

## Splunk Observability SignalFlow

```python
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','link.name','qos.class']).publish(label='Link QoS bps')
```

```python
A = data('agilent.network.site.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','qos.class']).publish(label='Site QoS bps')
```

```python
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['network.dscp','qos.class']).publish(label='DSCP to QoS')
```
