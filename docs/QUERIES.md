# SignalFlow queries

Site utilization by QoS:

```python
data('agilent.network.site.qos.utilization_percent', rollup='latest').max(
  by=['site.name', 'qos.class']
).publish()
```

Link speed:

```python
data('agilent.network.link.capacity_bits_per_second', rollup='latest').max(
  by=['site.name', 'link.name']
).publish()
```

Link utilization by QoS:

```python
data('agilent.network.link.qos.utilization_percent', rollup='latest').max(
  by=['site.name', 'link.name', 'qos.class']
).publish()
```

Top apps by QoS:

```python
data('agilent.network.top_talker.qos_app.bits_per_second', rollup='latest').sum(
  by=['site.name', 'qos.class', 'app.name']
).publish()
```

Trace samples:

```python
data('agilent.network.conversation.sample.bits_per_second', rollup='latest').max(
  by=['site.name', 'qos.class', 'app.name', 'conversation.id', 'trace.id']
).publish()
```
