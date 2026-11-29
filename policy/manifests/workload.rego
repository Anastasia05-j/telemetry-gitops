# Правила для манифестов приложения (Deployment, Rollout, Service, Ingress).
package main

workload_kinds := {"Deployment", "Rollout"}

required_labels := {
	"org.bstu.course": "RSIOT",
	"org.bstu.variant": "31",
	"org.bstu.slug": "230267-v31",
}

allowed_namespaces := {"gitops31", "gitops31-canary"}

image_pattern := `^ghcr\.io/anastasia05-j/telemetry:[0-9a-f]{40}$`

is_workload if workload_kinds[input.kind]

containers := input.spec.template.spec.containers if is_workload

# Образ только из своего реестра, тег - полный SHA коммита (latest запрещён).
deny contains msg if {
	some c in containers
	not regex.match(image_pattern, c.image)
	msg := sprintf("%s: образ %q должен быть ghcr.io/anastasia05-j/telemetry с тегом SHA коммита", [input.kind, c.image])
}

deny contains msg if {
	some key, value in required_labels
	object.get(input.metadata, ["labels", key], "") != value
	msg := sprintf("%s %s: нет label %s=%s", [input.kind, input.metadata.name, key, value])
}

deny contains msg if {
	is_workload
	some key, value in required_labels
	object.get(input.spec.template.metadata, ["labels", key], "") != value
	msg := sprintf("%s %s: в шаблоне пода нет label %s=%s", [input.kind, input.metadata.name, key, value])
}

deny contains msg if {
	not allowed_namespaces[input.metadata.namespace]
	msg := sprintf("%s %s: namespace %q не принадлежит стенду", [input.kind, input.metadata.name, object.get(input.metadata, "namespace", "")])
}

deny contains msg if {
	is_workload
	input.spec.replicas != 3
	msg := sprintf("%s: число реплик %v не соответствует варианту (3)", [input.kind, input.spec.replicas])
}

deny contains msg if {
	some c in containers
	some section in ["requests", "limits"]
	some resource in ["cpu", "memory"]
	not c.resources[section][resource]
	msg := sprintf("контейнер %s: не задано resources.%s.%s", [c.name, section, resource])
}

deny contains msg if {
	some c in containers
	some probe in ["readinessProbe", "livenessProbe"]
	not c[probe]
	msg := sprintf("контейнер %s: не задана %s", [c.name, probe])
}

deny contains msg if {
	is_workload
	object.get(input.spec.template.spec, ["securityContext", "runAsNonRoot"], false) != true
	msg := sprintf("%s: требуется securityContext.runAsNonRoot=true", [input.kind])
}

deny contains msg if {
	some c in containers
	object.get(c, ["securityContext", "allowPrivilegeEscalation"], true) != false
	msg := sprintf("контейнер %s: требуется allowPrivilegeEscalation=false", [c.name])
}

deny contains msg if {
	some c in containers
	not has_port(c, 8111)
	msg := sprintf("контейнер %s: не объявлен порт варианта 8111", [c.name])
}

deny contains msg if {
	input.kind == "Service"
	some p in input.spec.ports
	p.port != 8111
	msg := sprintf("Service %s: порт %v не соответствует варианту (8111)", [input.metadata.name, p.port])
}

has_port(c, number) if {
	some p in c.ports
	p.containerPort == number
}
