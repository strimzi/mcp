include ./Makefile.os
include ./Makefile.maven

PROJECT_NAME ?= mcp
RELEASE_VERSION ?= $(shell ./mvnw -q -N help:evaluate -Dexpression=project.version -DforceStdout 2>/dev/null)

DOCKER_TARGETS = docker_build docker_save docker_load docker_tag docker_push docker_delete_archive docker_amend_manifest docker_gha_sign_manifest docker_gha_sbom docker_gha_push_sbom

.PHONY: all
all: java_verify docker_build docker_push

.PHONY: clean
clean: java_clean

.PHONY: release
release: release_maven release_install

.PHONY: release_maven
release_maven:
	echo "Update pom versions to $(RELEASE_VERSION)"
	./mvnw $(MVN_ARGS) versions:set -DnewVersion=$(shell echo $(RELEASE_VERSION) | tr a-z A-Z) -DgenerateBackupPoms=false

.PHONY: release_install
release_install:
	echo "Pin the install image to quay.io/strimzi/mcp:$(RELEASE_VERSION)"
	cd install/strimzi-mcp/base && kustomize edit set image "quay.io/strimzi/mcp:$(RELEASE_VERSION)"

.PHONY: docu_check
docu_check:
	./mvnw $(MVN_ARGS) -N -Pdocs package

.PHONY: print_version
print_version:
	@echo $(RELEASE_VERSION)

.PHONY: $(DOCKER_TARGETS)
$(DOCKER_TARGETS):
	$(MAKE) -C docker-images $@
