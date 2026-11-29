package main

labels := {"org.bstu.course": "RSIOT", "org.bstu.variant": "31", "org.bstu.slug": "230267-v31"}

change(type, actions, after) := {"resource_changes": [{
	"address": "test.res",
	"mode": "managed",
	"type": type,
	"change": {"actions": actions, "after": after},
}]}

test_good_namespace_passes if {
	count(deny) == 0 with input as change("kubernetes_namespace", ["create"], {"metadata": [{"name": "gitops31", "labels": labels}]})
}

test_namespace_delete_denied if {
	count(deny) == 1 with input as change("kubernetes_namespace", ["delete"], null)
}

test_foreign_namespace_denied if {
	count(deny) == 1 with input as change("kubernetes_namespace", ["create"], {"metadata": [{"name": "default", "labels": labels}]})
}

test_secret_in_configmap_denied if {
	count(deny) == 1 with input as change("kubernetes_config_map", ["create"], {"metadata": [{"name": "c", "labels": labels}], "data": {"DB_PASSWORD": "x"}})
}
