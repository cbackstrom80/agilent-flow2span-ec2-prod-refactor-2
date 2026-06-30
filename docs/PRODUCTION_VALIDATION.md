# Production validation queries

Use these charts without dashboard filters first. Add `deployment.environment = AGILENT-NETWORK-PROD` only after you confirm the streams exist.

## Site QoS bandwidth

```python
A = data('agilent.network.site.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'qos.class']).publish(label='Agilent site QoS bps')
```

## Link QoS utilization

```python
A = data('agilent.network.link.qos.utilization_percent', rollup='latest', extrapolation='last_value', maxExtrapolations=2).mean(by=['site.name', 'link.name', 'qos.class']).publish(label='Agilent link QoS utilization')
```

## Top talkers

```python
A = data('agilent.network.top_talker.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'client.ip', 'app.name']).top(20).publish(label='Agilent top talkers')
```

## Client conversations

```python
A = data('agilent.network.top_talker.client_conversation.bytes', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name', 'client.ip', 'conversation.name']).top(20).publish(label='Agilent client conversations')
```
