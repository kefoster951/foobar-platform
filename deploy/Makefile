# Usage: make diff-us | apply-us | delete-us   (same for eu)
# Kube contexts are created by `make kubeconfig` in terraform-eks/infra.
CONTEXT_us := foobar-us
CONTEXT_eu := foobar-eu

diff-%:
	kubectl --context $(CONTEXT_$*) diff -k overlays/$* || true

apply-%:
	kubectl --context $(CONTEXT_$*) apply -k overlays/$*

# Deletes the PVC too, so its EBS volume is released before the cluster is destroyed.
delete-%:
	kubectl --context $(CONTEXT_$*) delete -k overlays/$* --ignore-not-found

.PHONY: diff-% apply-% delete-%
