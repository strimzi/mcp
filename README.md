# MCP

[![Build](https://github.com/strimzi/mcp/actions/workflows/build.yml/badge.svg)](https://github.com/strimzi/mcp/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/strimzi/mcp)](https://github.com/strimzi/mcp/releases/latest)
[![License](https://img.shields.io/github/license/strimzi/mcp)](LICENSE)
![Java](https://img.shields.io/badge/Java-21%2B-blue)

This repository provides Model Context Protocol (MCP) servers that give AI assistants direct access to Kubernetes-based streaming infrastructure.
Each component of your streaming stack gets its own MCP server that can be deployed independently.

Works with any MCP-compatible client including Claude Code, Claude Desktop, VS Code, Copilot, and more.

## MCP servers

| Server | Description |
|--------|-------------|
| [MCP Server for Strimzi](mcp-server/) | Manage and troubleshoot Strimzi-managed Kafka clusters on Kubernetes |

## Key capabilities

The MCP servers leverage the full MCP specification:

- **Prompt templates** -- Structured diagnostic workflows that guide the LLM step-by-step through complex troubleshooting
- **Resource templates** -- Live cluster state exposed as structured context that clients can attach directly to conversations
- **Resource subscriptions** -- Kubernetes watches that push real-time notifications when cluster state changes
- **Completions** -- Dynamic autocomplete for parameters (namespaces, cluster names, topics) powered by live Kubernetes queries
- **Progress and cancellation** -- Long-running operations report progress and support mid-operation cancellation

## Quickstart

```bash
kubectl apply -k "https://github.com/strimzi/mcp/install/strimzi-mcp/overlays/dev?ref=<release-tag>"   # deploy (tags: releases page)
kubectl -n strimzi-mcp rollout status deploy/strimzi-mcp                                               # wait until ready
kubectl -n strimzi-mcp port-forward svc/strimzi-mcp 8080:8080                                          # expose locally
claude mcp add --transport http strimzi http://localhost:8080/mcp                                      # connect a client (Claude Code shown)
```

The server needs Strimzi-managed Kafka resources to inspect; the getting started guide shows how to set up a test cluster
and how to connect other clients.
Build the guide to HTML with `./mvnw -N -Pdocs package` and open `target/documentation/index.html`.

## Getting started

Pick a server from the table above and follow its getting started guide.
For the full documentation, see the [`documentation/`](documentation/) directory (modular AsciiDoc).
Build it to HTML locally with `./mvnw -N -Pdocs package` (output in `target/documentation/`).

## Development

```bash
./mvnw compile              # Compile all modules (includes checkstyle)
./mvnw test                 # Run unit tests
./mvnw verify -Psystemtest  # Run system tests (requires Kubernetes cluster)
```

For more details:

- [Contributing](CONTRIBUTING.md) -- Contribution workflow and guidelines
- [Testing](dev/docs/TESTING.md) -- Unit and system test guide

## Built with

- [Quarkus](https://quarkus.io/) -- Cloud-native Java framework
- [Fabric8 Kubernetes Client](https://github.com/fabric8io/kubernetes-client) -- Kubernetes API access
- [Quarkus MCP Server](https://docs.quarkiverse.io/quarkus-mcp-server/dev/index.html) -- MCP protocol implementation

## Getting help

- [Strimzi Users mailing list](https://lists.cncf.io/g/cncf-strimzi-users/topics)
- [#strimzi channel on CNCF Slack](https://slack.cncf.io/)
- [Strimzi GitHub Discussions](https://github.com/strimzi/strimzi-kafka-operator/discussions)

## Contributing

You can contribute by raising issues, opening pull requests, improving the documentation, or talking about the project.
See [CONTRIBUTING.md](CONTRIBUTING.md) to get started, and the [Join Us](https://strimzi.io/join-us/) page for more ways to get involved.
To get in touch first, use the [Strimzi Dev mailing list](https://lists.cncf.io/g/cncf-strimzi-dev/topics) or the [#strimzi channel on CNCF Slack](https://slack.cncf.io/).

The project follows the Strimzi [governance](GOVERNANCE.md), [Code of Conduct](CODE_OF_CONDUCT.md) and [AI contribution policy](https://github.com/strimzi/governance/blob/main/AI_POLICY.md).

## Security

To report a vulnerability, follow the organisation-wide [security policy](https://github.com/strimzi/.github/blob/main/SECURITY.md).

## License

[Apache License 2.0](LICENSE)
