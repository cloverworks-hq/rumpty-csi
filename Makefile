SHELL := /usr/bin/env bash -o errexit -o nounset -o pipefail
.DEFAULT_GOAL := check

KUBE_VERSION ?= 1.36.0
CHARTS := charts/rumpty-csi-infra charts/rumpty-csi-tenant
RENDER_DIR := _out/rendered
INFRA_TEST_VALUES := --namespace infra-example \
	--set clusterUID=01a2c9ab-0000-7000-8000-000000000001 \
	--set 'platformAPI.cidrs={192.0.2.10/32}' \
	--set 'allowedInfraStorageClasses={infra-example-class}'
TENANT_TEST_VALUES := --namespace rumpty-csi \
	--set storageClass.infraStorageClassName=infra-example-class

.PHONY: check lint yamllint helm-lint render kubeconform unit clean

check: lint unit

lint: yamllint helm-lint kubeconform

yamllint:
	yamllint --strict .

helm-lint:
	helm lint --strict charts/rumpty-csi-tenant $(TENANT_TEST_VALUES)
	helm lint --strict charts/rumpty-csi-infra $(INFRA_TEST_VALUES)

render:
	mkdir -p $(RENDER_DIR)
	helm template rumpty-csi charts/rumpty-csi-tenant $(TENANT_TEST_VALUES) > $(RENDER_DIR)/tenant.yaml
	helm template csi charts/rumpty-csi-infra $(INFRA_TEST_VALUES) > $(RENDER_DIR)/infra.yaml

kubeconform: render
	kubeconform -strict -summary -kubernetes-version $(KUBE_VERSION) \
		-schema-location default \
		-schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
		$(RENDER_DIR)/*.yaml

unit:
	for chart in $(CHARTS); do helm unittest --strict "$$chart"; done

clean:
	rm -rf _out
