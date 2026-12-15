PROJECT_NAME := mcp
quarkus_app := ../../mcp-server/target/quarkus-app

clean:
	rm -rf ./tmp

# Always recopy the Quarkus application so that a stale copy is never shipped
tmp/quarkus-app:
	@test -d $(quarkus_app) || { echo "$(quarkus_app) not found — run make java_install first"; exit 1; }
	rm -rf ./tmp
	mkdir -p ./tmp
	cp -R $(quarkus_app) ./tmp/quarkus-app

docker_build: tmp/quarkus-app docker_build_default

# The copy must happen before the image build (make may run the pattern rule prerequisite first)
docker_build_default: tmp/quarkus-app

include ../../Makefile.docker

.PHONY: clean tmp/quarkus-app
