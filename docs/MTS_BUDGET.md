# MTS budget model

Target budget: 1.25M MTS.

Estimated steady-state POC shape for 75 sites:

| Layer | Estimated MTS |
|---|---:|
| Site QoS metrics, 75 sites x ~8 QoS classes x 3 metrics | ~1,800 |
| Link QoS metrics, 150 links x ~8 QoS classes x 3 metrics | ~3,600 |
| Link/site capacity metrics | <500 |
| Bounded top-talker derived metrics | Depends on `top_talkers.limit`; default 750/window |
| Conversation trace sample metrics | default 750/window |

Even with generous churn, the designed steady-state metric namespace should be far below 1.25M MTS. The larger risk is not the site/link QoS layer; it is unbounded conversation/IP/trace dimensions. That is why raw conversation detail is primarily preserved in traces.
