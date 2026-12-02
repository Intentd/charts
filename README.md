# intentd charts

Helm charts from intentd. For now one: **[data-services](data-services/README.md)**.

`data-services` declares data services from values, for the operators that run them: PostgreSQL (CloudNativePG), MariaDB (mariadb-operator), RabbitMQ (RabbitMQ Cluster and Messaging Topology Operators), Redis (OT Redis Operator) and Kafka (Strimzi). Clusters, databases, roles, users, grants, vhosts, permissions, Redis instances and Kafka topics, with credentials from Secrets or External Secrets. The operators must be running; the chart installs the instances, not the operators.

[jig](https://github.com/intentd/jig) installs it for `environment.ecosystem`.

```console
helm install data-services oci://ghcr.io/intentd/charts/data-services --version 0.1.0 \
  --namespace data --create-namespace --values values.yaml
```

Its values are in [data-services/README.md](data-services/README.md).

## Releasing

A `data-services-v<version>` tag publishes the chart to `oci://ghcr.io/intentd/charts` ([release-data-services.yml](.github/workflows/release-data-services.yml)), at the version in its `Chart.yaml`.

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Apache 2.0. See [LICENSE](LICENSE).
