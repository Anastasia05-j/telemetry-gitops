# Правила для плана Terraform (вывод terraform show -json).
package main

namespaced_prefix := "gitops31"

# Удаление namespace уничтожает всё приложение, поэтому конвейер его не пропускает.
deny contains msg if {
	some rc in input.resource_changes
	rc.type == "kubernetes_namespace"
	"delete" in rc.change.actions
	msg := sprintf("%s: план удаляет или пересоздаёт namespace", [rc.address])
}

deny contains msg if {
	some rc in managed
	some key in ["org.bstu.course", "org.bstu.variant", "org.bstu.slug"]
	not rc.change.after.metadata[0].labels[key]
	msg := sprintf("%s: нет label %s", [rc.address, key])
}

deny contains msg if {
	some rc in managed
	rc.type == "kubernetes_namespace"
	not startswith(rc.change.after.metadata[0].name, namespaced_prefix)
	msg := sprintf("%s: имя namespace должно начинаться с %s", [rc.address, namespaced_prefix])
}

# ConfigMap не шифруется, а план попадает в git: секретные ключи в нём недопустимы.
deny contains msg if {
	some rc in managed
	rc.type == "kubernetes_config_map"
	some key, _ in rc.change.after.data
	regex.match(`(?i)(password|passwd|secret|token|api_?key)`, key)
	msg := sprintf("%s: ключ %s похож на секрет; ConfigMap для секретов не предназначен", [rc.address, key])
}

# Ресурсы, которые остаются после применения плана.
managed := [rc |
	some rc in input.resource_changes
	rc.mode == "managed"
	rc.change.after != null
]
