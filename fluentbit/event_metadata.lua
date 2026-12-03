-- Webhook and Loki receivers read these texts, which the JSON event does not carry
function set_metadata(tag, timestamp, record)
    local level = "IS-IS L" .. (record["level_number"] or "")
    local topology = ""
    if record["mt_id"] then
        topology = " MT " .. record["mt_id"]
    end
    local index, text
    local event_name = record["event_name"]
    if event_name == "temetric" then
        index, text = "isis-watcher-temetric-changes", " te link attributes changed"
    elseif event_name == "node" then
        index = "isis-watcher-node-changes"
        text = " node " .. (record["event_object"] or "") .. " " .. (record["attribute"] or "") .. " changed: " .. (record["old_value"] or "") .. " -> " .. (record["new_value"] or "")
    elseif event_name == "metric" or event_name == "network" then
        local object = event_name == "metric" and (" between " .. (record["event_object"] or "") .. "-" .. (record["event_detected_by"] or "")) or ""
        local kind = event_name == "metric" and "" or " network"
        if record["new_cost"] == "-1" then
            index, text = "isis-watcher-updown-events", kind .. " down" .. object
        elseif record["old_cost"] == "-1" then
            index, text = "isis-watcher-updown-events", kind .. " up" .. object
        else
            index, text = "isis-watcher-costs-changes", event_name == "metric" and " link cost changed" or " network cost changed"
        end
    else
        return 0, timestamp, record
    end
    record["metadata"] = record["metadata"] or {}
    record["metadata"]["elasticsearch_index"] = index
    record["metadata"]["webhook_item_value"] = level .. topology .. text
    return 2, timestamp, record
end
