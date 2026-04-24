# Wurst Practices — convenience targets (run from repo root).
ROOT := $(CURDIR)
SCRIPTS := $(ROOT)/scripts
REPORTS := $(ROOT)/reports

KUBE_LINTER ?= kube-linter
.PHONY: help apply apply-popeye-obs lint kube-linter popeye dvo dvo-report scan clean clean-reports chmod-scripts

.DEFAULT_GOAL := help

help:
	@echo "Wurst Practices — targets"
	@echo ""
	@echo "  make lint          Static analysis (kube-linter → reports/kube-linter.txt)"
	@echo "  make kube-linter   Same as lint"
	@echo "  make popeye        Live cluster scan (requires kubeconfig; all namespaces, spinach exclusions)"
	@echo "  make dvo           Deploy Deployment Validation Operator via OLM (OpenShift only; no-op on vanilla k8s)"
	@echo "  make dvo-report    Fetch live DVO findings from the metrics endpoint → reports/dvo.txt"
	@echo "  make scan          lint + popeye + dvo (use: make -k scan if any step exits non-zero)"
	@echo "  make apply            Apply all manifests (uses oc if logged in, else kubectl)"
	@echo "  make apply-popeye-obs Example: Popeye CronJob + Pushgateway + Prometheus + Grafana (+ prints Grafana Route URL on OpenShift)"
	@echo "  make clean-reports Remove reports/"
	@echo "  make clean         Alias for clean-reports"
	@echo "  make chmod-scripts chmod +x scripts/*.sh"
	@echo ""
	@echo "Variables:"
	@echo "  KUBE_LINTER=/path/to/kube-linter  (default: kube-linter on PATH)"
	@echo "  APPLY_DEPRECATED_INGRESS=true     (with apply: try deprecated Ingress API)"
	@echo "  DVO_CATALOG_SOURCE=<name>         (default: community-operators)"
	@echo "  DVO_CHANNEL=<channel>             (default: alpha)"
	@echo "  DVO_NAMESPACE=<namespace>         (default: deployment-validation-operator)"
	@echo ""

chmod-scripts:
	chmod +x $(SCRIPTS)/*.sh

apply: chmod-scripts
	$(SCRIPTS)/apply-all.sh

apply-popeye-obs: chmod-scripts
	$(SCRIPTS)/apply-popeye-observability.sh

lint kube-linter: chmod-scripts
	@mkdir -p $(REPORTS)
	KUBE_LINTER=$(KUBE_LINTER) $(SCRIPTS)/scan-kube-linter.sh

popeye: chmod-scripts
	$(SCRIPTS)/scan-popeye.sh

dvo: chmod-scripts
	$(SCRIPTS)/deploy-dvo.sh

dvo-report:
	@mkdir -p $(REPORTS)
	@echo "Fetching DVO findings from metrics endpoint…"
	@kubectl exec -n deployment-validation-operator deployment/deployment-validation-operator \
	  -- curl -s http://localhost:8383/metrics \
	  | grep '^deployment_validation_operator_[a-z]' \
	  > $(REPORTS)/dvo.txt
	@echo "Written to $(REPORTS)/dvo.txt ($$(wc -l < $(REPORTS)/dvo.txt) findings)"

scan: lint popeye dvo

clean clean-reports:
	rm -rf $(REPORTS)
