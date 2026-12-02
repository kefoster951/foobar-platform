# Usage: make diff-us | apply-us | diff-eu | apply-eu
# Kube contexts are created by `make kubeconfig` in terraform-eks/infra.
CONTEXT_us := foobar-us
CONTEXT_eu := foobar-eu

diff-%:
	kubectl --context $(CONTEXT_$*) diff -k overlays/$* || true

apply-%:
	kubectl --context $(CONTEXT_$*) apply -k overlays/$*

.PHONY: diff-% apply-%
