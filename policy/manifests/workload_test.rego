package main

good := {
	"kind": "Deployment",
	"metadata": {"name": "telemetry", "namespace": "gitops31", "labels": required_labels},
	"spec": {"replicas": 3, "template": {
		"metadata": {"labels": required_labels},
		"spec": {
			"securityContext": {"runAsNonRoot": true},
			"containers": [{
				"name": "telemetry",
				"image": "ghcr.io/anastasia05-j/telemetry:0123456789abcdef0123456789abcdef01234567",
				"ports": [{"containerPort": 8111}],
				"resources": {"requests": {"cpu": "1", "memory": "1Mi"}, "limits": {"cpu": "1", "memory": "1Mi"}},
				"readinessProbe": {},
				"livenessProbe": {},
				"securityContext": {"allowPrivilegeEscalation": false},
			}],
		},
	}},
}

with_image(image) := json.patch(good, [{"op": "replace", "path": "/spec/template/spec/containers/0/image", "value": image}])

test_good_manifest_passes if {
	count(deny) == 0 with input as good
}

test_latest_tag_denied if {
	count(deny) == 1 with input as with_image("ghcr.io/anastasia05-j/telemetry:latest")
}

test_foreign_registry_denied if {
	count(deny) == 1 with input as with_image("docker.io/library/nginx:0123456789abcdef0123456789abcdef01234567")
}

test_missing_limits_denied if {
	bad := json.patch(good, [{"op": "remove", "path": "/spec/template/spec/containers/0/resources/limits"}])
	count(deny) == 2 with input as bad
}

test_wrong_replicas_denied if {
	bad := json.patch(good, [{"op": "replace", "path": "/spec/replicas", "value": 1}])
	count(deny) == 1 with input as bad
}

test_missing_slug_denied if {
	bad := json.patch(good, [{"op": "remove", "path": "/metadata/labels/org.bstu.slug"}])
	count(deny) == 1 with input as bad
}
