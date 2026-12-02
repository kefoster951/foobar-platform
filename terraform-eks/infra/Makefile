.PHONY: init plan apply kubeconfig destroy

init:
	terraform init -backend-config=../backend.hcl

plan:
	terraform plan -out=tfplan

apply:
	terraform apply tfplan

kubeconfig:
	@terraform output -json | jq -r '.us.value.kubeconfig, .eu.value.kubeconfig' | sh

destroy:
	terraform destroy
