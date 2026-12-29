# IS-IS Watcher Release Notes v4.3.0

* **An outage of Topolograph loses no changes.** The watcher keeps them in a file of up to 500 MB and sends them in order when Topolograph answers again. A restart of the watcher starts with a new complete topology instead.
* **Events carry the time of the change.** An event is written when the LSP arrives, with the time of that packet. A LAN neighbor that goes down is reported at once, before it took 15 seconds.
* **Traffic engineering of every link.** The topology carries admin groups, bandwidths, TE metric and SRLG of point-to-point and LAN links. TE switched on or off on an interface is an event.
* **Host up/down events are gone.** They repeated the adjacency events of the same router.
* **Self-hosted Topolograph.** The watcher works with a self-hosted Topolograph 3 that has an activation code.
* **Docker install.** The watcher sends its events to Topolograph itself; Fluent Bit and Logstash remain for ELK, Zabbix, Loki and webhooks and read the JSON event log. The image connects over HTTPS.
* **Licence.** The files of this repository are under MIT, the announcement filter in `filter/` under GPL 3. Earlier versions keep their licence.

## Upgrade
Upgrade Topolograph first, then run the command from **Monitoring → + Add watcher** again. With the Docker install every watcher of the host restarts once, and the Fluent Bit that delivered events to Topolograph is removed. A Fluent Bit or Logstash you run for your own exports stays; restart it to read the new log format.

## Compatibility

| IS-IS Watcher | Topolograph |
|---|---|
| v4.3.0 | the release published together with it, or later |
