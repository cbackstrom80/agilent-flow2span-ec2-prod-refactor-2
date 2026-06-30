#!/usr/bin/env python3
"""
Idempotently patch OTel Contrib netflowreceiver parser.go so parsed NetFlow
records expose ToS/DSCP/QoS fields as structured log attributes.

This intentionally avoids `patch(1)` during EC2/customer builds because repeated builds
and minor upstream context drift can make unified patches brittle. The inserted
code is marker-based and safe to re-run.
"""
from __future__ import annotations

import sys
from pathlib import Path

HELPERS = r'''
func dscpFromTOS(tos uint32) uint32 {
	// The DSCP value is the most significant 6 bits of the IPv4 ToS / IPv6
	// traffic class field. ECN is kept separately as the lower 2 bits.
	return (tos >> 2) & 0x3f
}

func ecnFromTOS(tos uint32) uint32 {
	return tos & 0x03
}

func dscpName(dscp uint32) string {
	switch dscp {
	case 0:
		return "be"
	case 8:
		return "cs1"
	case 10:
		return "af11"
	case 12:
		return "af12"
	case 14:
		return "af13"
	case 16:
		return "cs2"
	case 18:
		return "af21"
	case 20:
		return "af22"
	case 22:
		return "af23"
	case 24:
		return "cs3"
	case 26:
		return "af31"
	case 28:
		return "af32"
	case 30:
		return "af33"
	case 32:
		return "cs4"
	case 34:
		return "af41"
	case 36:
		return "af42"
	case 38:
		return "af43"
	case 40:
		return "cs5"
	case 46:
		return "ef"
	case 48:
		return "cs6"
	case 56:
		return "cs7"
	default:
		return fmt.Sprintf("dscp_%d", dscp)
	}
}

func qosClassFromDSCP(dscp uint32) string {
	switch {
	case dscp == 46:
		return "voice"
	case dscp == 34 || dscp == 36 || dscp == 38:
		return "video"
	case dscp == 26 || dscp == 28 || dscp == 30:
		return "critical_data"
	case dscp == 48 || dscp == 56:
		return "network_control"
	case dscp == 8:
		return "scavenger"
	case dscp == 0:
		return "best_effort"
	default:
		return "other"
	}
}
'''

ATTRS = r'''
	// Flow2Span QoS/DSCP patch: begin.
	// QoS / differentiated services attributes. These are intentionally emitted
	// as low-cardinality normalized attributes so downstream connectors can build
	// QoS metrics without parsing the raw message body.
	tos := pm.IpTos
	dscp := dscpFromTOS(tos)
	ecn := ecnFromTOS(tos)
	r.Attributes().PutInt("flow.tos", int64(tos))
	r.Attributes().PutInt("network.tos", int64(tos))
	r.Attributes().PutInt("flow.dscp", int64(dscp))
	r.Attributes().PutInt("network.dscp", int64(dscp))
	r.Attributes().PutInt("network.ecn", int64(ecn))
	r.Attributes().PutStr("flow.qos.name", dscpName(dscp))
	r.Attributes().PutStr("flow.qos.class", qosClassFromDSCP(dscp))

	// Extra network context that exists in GoFlow2 but was previously dropped by
	// the OTel receiver. These are useful for site/link attribution and should be
	// kept off unbounded aggregate metrics unless explicitly whitelisted.
	r.Attributes().PutInt("network.interface.in", int64(pm.InIf))
	r.Attributes().PutInt("network.interface.out", int64(pm.OutIf))
	r.Attributes().PutInt("network.inner_vlan.id", int64(pm.SrcVlan))
	r.Attributes().PutInt("network.outer_vlan.id", int64(pm.DstVlan))
	r.Attributes().PutInt("network.vlan.id", int64(pm.VlanId))
	r.Attributes().PutInt("flow.forwarding_status", int64(pm.ForwardingStatus))
	// Flow2Span QoS/DSCP patch: end.
'''


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: patch_netflowreceiver_qos.py /path/to/parser.go", file=sys.stderr)
        return 2

    path = Path(sys.argv[1])
    text = path.read_text()
    original = text

    if '"fmt"' not in text:
        if 'import (\n\t"errors"\n' in text:
            text = text.replace('import (\n\t"errors"\n', 'import (\n\t"errors"\n\t"fmt"\n', 1)
        else:
            raise RuntimeError('could not find import block with "errors" to add fmt')

    if 'func dscpFromTOS(' not in text:
        marker = '// addMessageAttributes parses the message attributes and adds them to the log record'
        if marker not in text:
            raise RuntimeError('could not find addMessageAttributes marker for helper insertion')
        text = text.replace(marker, HELPERS + '\n' + marker, 1)

    if 'Flow2Span QoS/DSCP patch: begin' not in text and 'r.Attributes().PutInt("flow.tos"' not in text:
        needle = '\tr.Attributes().PutInt("flow.tcp_flags", int64(pm.TcpFlags))\n'
        if needle not in text:
            raise RuntimeError('could not find flow.tcp_flags attribute insertion point')
        text = text.replace(needle, needle + ATTRS, 1)

    if text == original:
        print(f"NetFlow receiver QoS/DSCP patch already present: {path}")
    else:
        path.write_text(text)
        print(f"NetFlow receiver QoS/DSCP patch applied: {path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
