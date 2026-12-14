# Contributing

The MCP servers follow the contribution process of the Strimzi project:

- [Contributing guide](https://github.com/strimzi/.github/blob/main/CONTRIBUTING.md)
- [Code of Conduct](CODE_OF_CONDUCT.md) and [governance](GOVERNANCE.md)
- [AI contribution policy](https://github.com/strimzi/governance/blob/main/AI_POLICY.md): disclose AI use in the pull request description, never in commit trailers

Issues and pull requests use the [Strimzi templates](https://github.com/strimzi/.github/tree/main/.github).
Comment on an issue and wait to be assigned before you open a pull request for it.

## Getting started

1. Fork the repository and create a branch
2. Make your changes following the code style and patterns in [AGENTS.md](AGENTS.md)
3. Write tests for new functionality
4. Run `./mvnw compile` to verify checkstyle compliance
5. Run `./mvnw test` to ensure all tests pass
6. Sign off every commit (`git commit -s`), as required by the [Developer Certificate of Origin](https://developercertificate.org/)
7. Open a pull request

## Build and test

```bash
./mvnw compile              # Compile and run checkstyle
./mvnw test                 # Run unit tests
./mvnw verify -Pcoverage    # Run tests with JaCoCo code coverage
./mvnw verify -Psystemtest  # Run system tests (requires Kubernetes cluster)
```

## Local cluster development

Set up a local Strimzi environment for testing:

```bash
# Deploy Strimzi operator and Kafka cluster
./dev/scripts/setup-strimzi.sh deploy

# With Prometheus for metrics
./dev/scripts/setup-strimzi.sh deploy --prometheus

# With Loki for log collection (standalone Loki + Alloy on plain Kubernetes; OpenShift needs --ocp for LokiStack)
./dev/scripts/setup-strimzi.sh deploy --loki

# With both, on OpenShift (--ocp selects LokiStack and Thanos)
./dev/scripts/setup-strimzi.sh deploy --prometheus --loki --ocp

# With Jaeger for distributed tracing
./dev/scripts/setup-jaeger.sh deploy

# Teardown when done
./dev/scripts/setup-strimzi.sh teardown
./dev/scripts/setup-jaeger.sh teardown
```

Build the container image and deploy to a local cluster:

```bash
# Build the image
make java_install docker_build
docker tag strimzi/mcp:latest quay.io/strimzi/mcp:dev   # with Podman: DOCKER_CMD=podman, image is localhost/strimzi/mcp:latest

# Deploy (with Kind, Minikube, k3d image loading, or OpenShift)
./dev/scripts/dev-deploy.sh quay.io/strimzi/mcp:dev --kind
./dev/scripts/dev-deploy.sh quay.io/strimzi/mcp:dev --minikube
./dev/scripts/dev-deploy.sh quay.io/strimzi/mcp:dev --k3d
./dev/scripts/dev-deploy.sh quay.io/strimzi/mcp:dev --ocp
./dev/scripts/dev-deploy.sh quay.io/strimzi/mcp:dev --ocp --loki --prometheus

# Add --sensitive to grant Secret access (certificate and Drain Cleaner TLS checks)
./dev/scripts/dev-deploy.sh quay.io/strimzi/mcp:dev --ocp --loki --prometheus --sensitive

# Or build and push to a custom registry, then deploy
make java_install docker_build
DOCKER_REGISTRY=quay.io DOCKER_ORG=your-user DOCKER_TAG=test make docker_tag docker_push

./dev/scripts/dev-deploy.sh quay.io/your-user/mcp:test
```

## Code style and patterns

All code style rules, architecture patterns, and conventions are documented in [AGENTS.md](AGENTS.md).

Key points:

- Checkstyle runs during compile and must pass
- All public types, methods, and fields require Javadoc
- Use `final` on method parameters
- Use `InputUtils.normalizeInput()` for all user-supplied input
- Every file must end with a newline

## Coding agent skills

Shared skills for coding agents (code review, test coverage, MCP tool guides)
live in [`.agents/skills/`](.agents/skills/). These are consumed by multiple tools:

- **Claude Code**: symlinks in `.claude/commands/` (slash commands)
- **Bob**: wrapper SKILL.md files in `.bob/skills/`
- **Cursor**: rules in `.cursor/rules/`
- **GitHub Copilot**: `.github/copilot-instructions.md`
- **Windsurf**: `.windsurfrules`

When adding a new skill, see [`.agents/README.md`](.agents/README.md) for instructions.

## License

By contributing, you agree that your contributions will be licensed under the [Apache License 2.0](LICENSE).
