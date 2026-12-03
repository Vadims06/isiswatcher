# IS-IS watcher. Tracking IS-IS topology changes in Real-Time

![IS-IS watcher containerlab](container_lab.drawio.png)   

This lab consists of 6 FRR routers (FRR 10.8, SRv6 enabled on every router) and a single IS-IS Watcher. Each router is pre-configured to be part of an IS-IS domain with different network types. Any topology changes detected by the IS-IS Watcher are logged in the file `watcher/watcher.log`. The logging capabilities can be enhanced with tools like ELK or Topolograph, enabling features such as searching changes by time and exporting data to message brokers, Zabbix, and more. For further details, refer to the Links page.

### IS-IS Topology Watcher
IS-IS Watcher is a monitoring tool of IS-IS topology changes for network engineers. It works via passively listening to IS-IS control plane messages through a specially established IS-IS adjacency between IS-IS Watcher and one of the network device. *It assists in analyzing incidents by determining the precise time and location of events, as well as their distribution across the network in a retrospective manner.*  

#### Detected network events:
* IS-IS neighbor adjacency Up/Down
* IS-IS link cost changes
* IS-IS networks appearance/disappearance from the topology
* IS-IS TE attributes:
  * Administrative Group (color, resource class)
  * Maximum Link Bandwidth
  * Maximum Reservable Link Bandwidth
  * Unreserved Bandwidth
  * Traffic Engineering Default Metric

### Supported IS-IS TLV 
| TLV name                         | TLV | subTLV                 |
|----------------------------------|-----|------------------------|
| IS Reachability                  | 2   |                        |
| Extended IS Reachability   (new) | 22  | 3,6,8,9,10,11,12,13,18 |
| IPv4 Internal Reachability (old) | 128 |                        |
| IPv4 External Reachability (old) | 130 |                        |
| Extended IPv4 Reachability (new) | 135 |                        |
| IPv6 Reachability                | 236 |                        |

## Quickstart

1. [Install](https://containerlab.srlinux.dev/install/) containerlab.
2. Run the script to prepare environment:

    ```
    sudo ./prepare.sh
    ```

3. Start the lab
    ```
    sudo clab deploy --topo isis01.clab.yml
    ```

4. Check that Watcher is ready (usually it requires 10-15sec to be ready). Proceed to the next step once Watcher is ready.  
    ```
    sudo docker logs clab-isis01-isis-watcher
    ```
    Expected output:
    ```
    lsdb_output:Area lab:
    IS-IS Level-1 link-state database:
    LSP ID                  PduLen  SeqNumber   Chksum  Holdtime  ATT/P/OL
    0100.1001.0001.00-00 *    222   0x00000002  0x9611    1144    1/0/0
    Protocols Supp
    ISIS LSDB has been received
    Sniffing packets on interface: eth1
    ```

5. Start watching logs
    ```
    sudo tail -f watcher/logs/watcher1.isis.log
    ```

6. Change IS-IS settings on lab' routers. Connect to a router in another terminal
    ```
    sudo docker exec -it clab-isis01-router6 vtysh
    ```
    Change metric on the interface
    ```
    router6# conf t
    router6(config)# int eth1
    router6(config-if)# isis metric 66
    ```

    Add new stub network
    ```
    router6(config-if)# ip address 10.10.36.6/24
    ```

    Remove another one
    ```
    router6(config-if)# no ip address 3ffe::192:168:36:6/127
    ```

    Change unreserve bandwidth TE attribute on a link
    ```
    router6(config-if)# link-params
    router6(config-link-params)# unrsv-bw 1 9+06
    ```
    assign `admin group` on a link
    ```
    router6(config-link-params)# admin-grp 0xaa
    ``` 

    Shutdown adjancency
    ```
    router6(config-if)# shutdown
    ```

### IS-IS Watcher logs location
Available under `watcher` folder. To see them:
```
sudo tail -f watcher/logs/watcher1.isis.log
```

### Log format
Each event is one JSON object per line, for example:
```
{"area_num":"49.0001","asn":"65100","event_detected_by":"router2","event_name":"metric","event_object":"router3","event_status":"changed","graph_time":"","level_number":"1","local_ip_address":"192.168.23.1","new_cost":"222","object_status":"changed","old_cost":"10","protocol":"isis","remote_ip_address":"192.168.23.2","sesid":"","srcid":"","watcher_name":"isis-watcher"}
```
The log rotates by size: `watcher1.isis.log` becomes `watcher1.isis.log.1` at `WATCHER_LOGFILE_MAX_MB` megabytes (default 100).

> **Note**
`prepare.sh` creates `watcher/logs/` and the log file owned by the user that runs the lab.

### Links
* [IS-IS Watcher](https://github.com/Vadims06/isiswatcher) - IS-IS topology tracker    
