# IS-IS Watcher Release Notes v3.4.0

Image: `vadims06/isis-watcher:v3.4.0`. For Topolograph 2.x.

## Changes

* **Announcement filter.** The XDP filter is replaced by a filter on the watcher's own link, on by default. Of all LSPs only the watcher's own one leaves, with the link subnet as its only prefix and only the TLVs FRR puts there; any other TLV type and any sub-TLV in reachability and router capability TLVs are dropped. FRR starts only after the filter is attached, so nothing leaves before it.
* **Macvlan mode.** A third connection mode next to GRE and BGP-LS: the watcher forms an IS-IS adjacency over a host interface (physical or VLAN) with one router on the segment, point-to-point only. The filter is always on in this mode.
* **Multi-topology.** Events of IS-IS MT 2 are reported, written to the log like their MT 0 counterparts.
* **Fixes.**
  * BGP-LS: the second withdraw of a point-to-point link logged a false `down` of another router ([#25](https://github.com/Vadims06/isiswatcher/issues/25)).
  * An older copy of an LSP was reported as a change.
  * Events about the watcher's own adjacency are no longer logged.
  * An LSP that arrived while the LSDB was being read could be lost.
  * A broken point-to-point link withdrew only one subnet of the cut-off router; default and aggregate routes now stay.
  * After a transit link recovered, host up events were replaced by a metric change.
  * A router name with characters outside `a-z 0-9 - . _` is replaced by its system ID.
  * A TE link without unreserved bandwidth logs `-1` per priority.
* The event log rotates by size.

## Upgrade

Use the image `vadims06/isis-watcher:v3.4.0` instead of `latest`: `latest` now points to IS-IS Watcher 4.x for Topolograph 3.x.

Watchers created before v3.4.0 have no `netns` node: stop the old lab, save its settings and logs, move its folder outside `watcher/`, recreate it with `client.py --action add_watcher` and redeploy. The `enable_xdp` and `disable_xdp` commands keep their names and now control the announcement filter.

Filter image: `vadims06/isis-filter:v2.1.0@sha256:ce6789f0eb50600c9f531ea3956a35632f68e395068b61b6160e1d8acd10e43d`.
