# IS-IS Watcher Release Notes v4.2.1

## Changes

* Announcement filter v2.1.0 allows only the expected TLVs in the watcher's own LSP and rejects unknown TLVs and reachability/router-capability sub-TLVs. Hello, CSNP and PSNP pass counters complement the drop counters.
* The filter attaches before FRR starts, both in containerlab and in the one-command bundle. If attaching it fails, FRR does not start.
* Containerlab installations share a dedicated `netns` node between the link, filter, FRR and watcher.
* The Python client uses the TC filter and supports a private macvlan interface on a physical or VLAN parent, with one point-to-point IS-IS neighbor. The filter is mandatory in macvlan mode.

## Upgrade

Reinstall the bundle from the command shown in Topolograph after the v4.2.1 bundle is available there. For containerlab, render the configuration again and redeploy it.

For older Python configurations without a `netns` node, stop the old lab, save its settings and logs, move its folder outside `watcher/`, recreate it with `python client.py --action add_watcher`, and redeploy. The existing `enable_xdp` and `disable_xdp` commands now control the TC filter and require the new configuration layout.

## Validation

The filter packet suite passes 149 cases across GRE and macvlan. The dedicated NIT scenario checks startup order, the watcher's own LSP, a blocked redistributed prefix at the router, and continued metric events.

Filter image: `vadims06/isis-filter:v2.1.0@sha256:ce6789f0eb50600c9f531ea3956a35632f68e395068b61b6160e1d8acd10e43d`.
