# Other exports: ELK, Zabbix, Loki, webhooks

A watcher installed with Docker sends its events to Topolograph and also writes them to a local log. Logstash or Fluent Bit can pass that log on to other systems: Kibana, Zabbix, Slack and other webhooks, Loki. A watcher started with one command keeps no local log.

The ELK integration was tested with the Basic ELK license.

## Discovering IS-IS logs in Kibana. Examples
### Cost attribute, metric
IS-IS cost changes on links  
![](cost-changes-raw-logs.png)

### IS-IS adjacency
Logs if IS-IS adjacency was Up/Down or any networks appeared/disappeared.  
![](host-updown-raw-logs.png)

### IS-IS TE metric
Latest events about links with admin group **17** with unreserved bandwidth for priority of 0 less than 100Mbits
![](kibana_discovery_te_log_with_admin_group_as_a_filter.png)

### Full IS-IS TE log
![](kibana_discovery_te_log.png)


## IS-IS topology change notification/alarming via Zabbix. Examples
Zabbix's dashboard with active alarms. It's universal method to track OSPF and IS-IS events. *The screenshot is taken from OSPF watcher.*  
![](zabbix-ui/zabbix_dashboard_with_all_alarms.png)
### Zabbix IS-IS neighbor up/down alarm
This alarm tracks all new IS-IS/OSPF adjacencies or when a device loses its neighbor. *The screenshot is taken from OSPF watcher.*  
![](zabbix-ui/zabbix_ospf_neighbor_up_log_latest_data.png)
### Zabbix IS-IS Cost changed on transit links
Transit links are all links between active IS-IS/OSPF neighbors. If cost on a link was changed it might affect all actual/shortest paths traffic follows. *The screenshot is taken from OSPF watcher.*   
![](zabbix-ui/zabbix_ospf_link_cost_change_log_latest_data.png)
### Zabbix alert if IS-IS network was stopped announcing from node
If a subnet was removed from IS-IS/OSPF node (the node withdrew it from the announcement) it means the network from this node became unavailable for others, this event will be logged too. *The screenshot is taken from OSPF watcher.*  
![](zabbix-ui/zabbix_ospf_network_up_log_latest_data.png)

### Slack notification
HTTP POST messages can be easily accepted by messengers, which allows to get instant notifications of IS-IS/OSPF topology changes: *The screenshot is taken from OSPF watcher.*   
![](slack/slack_notification.PNG)


## Push IS-IS topology changes to Loki

You can configure [Loki](https://grafana.com/oss/loki/) to receive topology changes. Edit `.env` and set `EXPORT_TO_LOKI_BOOL` and `LOKI_URL`.

Both shippers declare the same stream labels, so one set of Grafana queries
works whichever of them you run:

| Label | Values |
|---|---|
| `job` | `topolograph-isis` |
| `event_name` | `network`, `host`, `metric`, `temetric`, `node` |
| `event_status` | `up`, `down`, `changed` |
| `area_num` | `49.0001` (IS-IS area) |
| `asn` | autonomous system number, e.g. `65001` |
| `watcher_name` | name of the watcher that reported the event |

Example query: `{job="topolograph-isis", event_status="down"}`


## Start an exporter
The exporters read the event log of a watcher [installed with Docker](../README.md#install-with-docker). Run the commands with sudo in `/opt/topolograph/isiswatcher`; the settings are in its `.env`.

| Exporter | Sends to | Command |
|---|---|---|
| Logstash | ELK, Zabbix, Loki, webhook | `docker compose --profile logstash up -d` |
| Fluent Bit | webhook, Loki | `docker compose --profile fluentbit up -d isis-fluentbit` |

Neither is needed for Topolograph: the watcher sends its events there itself. While the watcher has no valid lease from Topolograph it writes nothing to the log, so the exporters are silent too.

### ELK
* With an ELK of your own, set `ELASTIC_IP`, `ELASTIC_PORT`, `ELASTIC_USER_LOGIN` and `ELASTIC_USER_PASS` in `.env`, set `EXPORT_TO_ELASTICSEARCH_BOOL=True` and uncomment the Elastic output in `logstash/pipeline/logstash.conf`. If its certificate keeps the index-creator from connecting, create the index templates by hand:
  ```
  for template in logstash/index_template/*.json; do
    curl -u elastic:changeme -H 'Content-Type: application/json' -X PUT --data-binary "@$template" "http://<ELASTIC_IP>:9200/_index_template/$(basename "$template" .json)"
  done
  ```
* Without one, start [docker-elk](https://github.com/deviantony/docker-elk). For a demo, set the basic license and turn security off in `docker-elk/elasticsearch/config/elasticsearch.yml`:
  ```
  xpack.license.self_generated.type: basic
  xpack.security.enabled: false
  ```

> [!TIP]
> When the Elastic output cannot reach the ELK host, it blocks all other outputs, whatever `EXPORT_TO_ELASTICSEARCH_BOOL` says. Uncomment it only while ELK is running.

## Kibana settings
1. **Index Templates** 
Have been already created by `isis-logstash-index-creator` container in compose yaml file.
Open `Management -> Stack Management -> Index Management ->[ Index Templates ]` to make sure that the following templates are in the list:
* `isis-watcher-costs-changes`
* `isis-watcher-temetric-changes`     
* `isis-watcher-updown-events`
![](kibana_index_template.png)   
2. **Index Pattern**
Create indices with the same name as index templates
Go to:
old ELK `Stack Management/ Kibana/ Stack Management/ Index Pattern -> Create index pattern`
new ELK 8.x `Management -> Stack Management -> Index Management -> [ Indices ]`
then `Create index`
* isis-watcher-costs-changes
* isis-watcher-updown-events
* isis-watcher-temetric-changes
3. **Data View**
Create data view for two event types.
Go to `Management -> Stack Management -> Data Views`
then `Create data view`
```
Name: isis-watcher-costs-changes
Index pattern: isis-watcher-costs-changes
Timestamp field: use watcher time
```
![](kibana_data_view.png)   
Repeat the same for `isis-watcher-updown-events` and for `isis-watcher-temetric-changes`
As a result, there are two data views should be listed
![](kibana_data_view_list.png) 
> Note
What time to use @timestamp or watcher

It's better to use `watcher` time, because connection between Watcher and  Logstash can be lost, but the watcher continues to log all topology changes with the correct time. When the connection is repaired, all logs will be added to ELK and you can check the time of the incident. If you choose `@timestamp` - the time of all logs will be the time of their addition to ELK.  


4. **Additional checks**
Make sure that:
* `.env` has `EXPORT_TO_ELASTICSEARCH_BOOL=True`
* `./logstash/pipeline/logstash.conf` has ELK uncommented

 ## Zabbix settings
 Zabbix settings are available here ```/docs/zabbix-ui```. There are 4 hosts and items (host and item inside each host has the same names) are required:
 * isis_neighbor_up_down
 * isis_network_up_down
 * isis_link_cost_change
 * isis_stub_network_cost_change

## WebHook setting
1. Create a Slack app
2. Enable Incoming Webhooks
3. Create an Incoming Webhook (generates URL)
4. Uncomment `EXPORT_TO_WEBHOOK_URL_BOOL` in `.env`, set the URL to `WEBHOOK_URL`

## Browse your topology changes logs
 Text logs are available here `isiswatcher/watcher/logs/`
 If Topolograph is installed, logs are available under `Real-Time Monitoring` tab
 If ELK is installed, logs are available here http://localhost:5601/ -> `Analytics/Discover` `watcher-updown-events`. 


### Logs sample 1  
```
2023-01-01T00:00:00Z,demo-watcher,1,host,0200.1001.0002,down,0200.1001.0003,01Jan2023_00h00m00s_7_hosts,49.0002,12345
```

* `2023-01-01T00:00:00Z` - event timestamp
* `demo-watcher` - name of watcher
* `1` - IS-IS level
* `host` - event name: `host`, `network`, `metric`, `temetric`
* `0200.1001.0002` - event object. Watcher detected an event related to `0200.1001.0002` host
* `down` - event status: `down`, `up`, `changed`
* `0200.1001.0003` - event detected by this node.
* `01Jan2023_00h00m00s_7_hosts` - name of graph in Topolograph dashboard
* `49.0002` - area number
* `12345` - AS number
* `10.1.23.3` - Local IP address of detected node `0200.1001.0003` (available in 2.0.15)
* `10.1.23.2` - Remote IP address relative to the detected node `0200.1001.0003` (available in 2.0.16)
*Summary: `0200.1001.0003` on the interface with `10.1.23.3` IP address detected that `0200.1001.0002` host went down at `2023-01-01T00:00:00Z` in IS-IS level 1 in area 49.0002 in AS 12345*

### Logs sample 2  
```
2023-01-01T00:00:00Z,isis-watcher,2,metric,4ffe::192:168:23:2/127,changed,old_cost:10,new_cost:12,0200.1001.0002,stub,0200.1001.0002,01Jan2023_00h00m00s_7_hosts,49.0002,12345,external,1
```

* `2023-01-01T00:00:00Z` - event timestamp
* `isis-watcher` - name of watcher
* `2` - IS-IS level
* `metric` - event name: `host`, `network`, `metric`, `temetric`
* `4ffe::192:168:23:2/127` - event object. Watcher detected an event related to 4ffe::192:168:23:2/127` subnet
* `changed` - event status: `down`, `up`, `changed`
* `10` - old cost
* `12` - new cost
* `0200.1001.0002` - event detected by this node.
* `stub` - subnet type
* `0200.1001.0002` - since it's a stub network it has router id of terminated node.
* `01Jan2023_00h00m00s_7_hosts` - name of graph in Topolograph dashboard
* `49.0002` - area number
* `12345` - AS number
* `external` - subnet type internal|external
* `1` - subnet ext type 1|2. 0 for internal subnets
*Summary: `0200.1001.0002` detected that metric of `4ffe::192:168:23:2/127` stub network changed from `10` to `12` at `2023-01-01T00:00:00Z` in IS-IS level 2*

### Logs sample 3. TE  
```
2024-12-29T13:20:50.398Z,
isis-watcher,1,temetric,0200.1001.0002,changed,0_17_19_20_21_22_26_29_30,1000000000,1000000000,1000000008_1000000016_1000000024_1000000032_1000000040_1000000048_1000000056,11223344,0200.1001.0003,2024-07-28T18:03:05Z,49.0001,01Jan2023_00h00m00s_7_hosts,10.1.23.3,10.1.23.2

* `2023-01-01T00:00:00Z` - event timestamp
* `demo-watcher` - name of watcher
* `1` - IS-IS level
* `temetric` - event name: `host`, `network`, `metric`, `temetric`
* `0200.1001.0002` - event object. Watcher detected an event related to `0200.1001.0002` host
* `changed` - event status: `down`, `up`, `changed`
* `0_17_19_20_21_22_26_29_30` - 0, 17, 19, 20, 21, 22, 26, 29, 30 admin groups
* `1000000000` - Maximum Link Bandwidth (Sub-TLV 9) bits per sec
* `1000000000` - Maximum Reservable Link Bandwidth (Sub-TLV 10) bits per sec
* `1000000008_1000000016_1000000024_1000000032_1000000040_1000000048_1000000056` - Unreserved Bandwidth (Sub-TLV 11) for priority 0,..7 bits per sec
* `11223344` - Traffic Engineering Default Metric (Sub-TLV 18)
* `0200.1001.0003` - event detected by this node.
* `01Jan2023_00h00m00s_7_hosts` - name of graph in Topolograph dashboard
* `49.0002` - area number
* `12345` - AS number
* `10.1.23.3` - Local IP address of detected node `0200.1001.0003` (available in 2.0.15)
* `10.1.23.2` - Remote IP address relative to the detected node `0200.1001.0003` (available in 2.0.16)
```

FRR configuration
```
interface eth1
 ip address 20.168.23.1/24
 ip router isis lab
 ipv6 address 4ffe::192:168:23:2/127
 ipv6 router isis lab
 isis network point-to-point
 link-params
  admin-grp 0x647a0001
  enable
  metric 11223344
  max-bw 1e+08
  unrsv-bw 0 1.23e+06
  unrsv-bw 5 1.23e+06
!
router isis lab
 net 49.0002.0200.1001.0002.00
 mpls-te on
 mpls-te router-address 10.10.10.2
exit
```

## Troubleshooting Logstash
1. Check that `isis-logstash` from [docker-compose.yml](../docker-compose.yml) is running: `sudo docker ps`.
2. Uncomment `DEBUG_BOOL="True"` in `.env` and follow `sudo docker logs -f isis-logstash`.
3. Copy a line from the watcher log and append it to the same file, `watcher/logs/watcher<num>-....isis.log`: the Logstash log should print it. If not, check the Logstash container.

## Minimum Logstash version
 7.17.21, this version includes bug fix of [issues_281](https://github.com/logstash-plugins/logstash-input-file/issues/281), [issues_5115](https://github.com/elastic/logstash/issues/5115)

> [!NOTE]
> **HTTP output: Logstash vs Fluent Bit** — the `http` plugins use different `format` options and batching rules. Align your receiver with the body shape you send.
>
> * **Logstash** ([http output](https://www.elastic.co/guide/en/logstash/current/plugins-outputs-http.html)): `format` is one of `json` (default), `json_batch`, `form`, or `message`. With **`json`**, each request body is typically **one JSON object per event**. With **`json_batch`**, each request sends **one JSON array** containing a whole pipeline batch (common for Logstash-to-Logstash). `content_type` defaults from `format` (e.g. `application/json` for `json` / `json_batch`).
> * **Fluent Bit** ([http output](https://docs.fluentbit.io/manual/pipeline/outputs/http)): `Format` is one of `json` (default), `json_lines`, `json_stream`, `msgpack`, or `gelf`. With **`json`**, the body is a **JSON array** of records for a flush chunk. **`json_lines`** is newline-delimited JSON (one object per line). How many records appear in one POST is driven mainly by the engine **chunk** and the global **[SERVICE] `Flush`** interval, not by Logstash’s `json` vs `json_batch` switch.
>
> Example Fluent Bit pipeline for this repo: [`fluentbit/fluent-bit.yaml`](../fluentbit/fluent-bit.yaml).
