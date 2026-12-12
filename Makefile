include ./Makefile.os
include ./Makefile.maven

PROJECT_NAME ?= mcp
RELEASE_VERSION ?= $(shell ./mvnw -q -N help:evaluate -Dexpression=project.version -DforceStdout 2>/dev/null)
RELEASE_DIR = mcp-$(RELEASE_VERSION)
QUARKUS_APP = ./mcp-server/target/quarkus-app

DOCKER_TARGETS = docker_build docker_save docker_load docker_tag docker_push docker_delete_archive docker_amend_manifest docker_gha_sign_manifest docker_gha_sbom docker_gha_push_sbom

.PHONY: all
all: java_verify docker_build docker_push

.PHONY: clean
clean: java_clean

.PHONY: release
release: release_maven release_version release_pkg

.PHONY: release_maven
release_maven:
	echo "Update pom versions to $(RELEASE_VERSION)"
	./mvnw $(MVN_ARGS) versions:set -DnewVersion=$(shell echo $(RELEASE_VERSION) | tr a-z A-Z) -DgenerateBackupPoms=false

.PHONY: release_version
release_version:
	echo "Pin the install image to quay.io/strimzi/mcp:$(RELEASE_VERSION)"
	$(SED) -i 's/^\([[:space:]]*newTag:\).*/\1 $(RELEASE_VERSION)/' install/strimzi-mcp/base/kustomization.yaml

# Packages the server binaries as built, never builds them: locally run make java_install first,
# in the release workflow they come from binaries-mcp.tar of the source build run
.PHONY: release_pkg
release_pkg:
	@test -d $(QUARKUS_APP) || { echo "$(QUARKUS_APP) not found — run make java_install first"; exit 1; }
	rm -rf ./$(RELEASE_DIR)
	mkdir ./$(RELEASE_DIR)
	$(CP) -r ./install ./LICENSE ./README.md ./CHANGELOG.md $(QUARKUS_APP) ./$(RELEASE_DIR)/
	tar -z -cf ./$(RELEASE_DIR).tar.gz $(RELEASE_DIR)/
	rm -rf ./$(RELEASE_DIR)

.PHONY: docu_check
docu_check:
	./mvnw $(MVN_ARGS) -N -Pdocs package

.PHONY: print_version
print_version:
	@echo $(RELEASE_VERSION)

.PHONY: $(DOCKER_TARGETS)
$(DOCKER_TARGETS):
	$(MAKE) -C docker-images $@
