# data-services

Declares PostgreSQL, MariaDB, RabbitMQ, Redis and Kafka for an application from values: the clusters, and what lives
in them (databases, roles, users, grants, vhosts, permissions, topics). It renders only the operators' resources, so the operators must already run in
the cluster:

| Service | Operator | Resources rendered |
|---|---|---|
| PostgreSQL | [CloudNativePG](https://cloudnative-pg.io) | `Cluster` (with managed roles), `Database` |
| RabbitMQ | [Cluster Operator](https://github.com/rabbitmq/cluster-operator) and [Messaging Topology Operator](https://github.com/rabbitmq/messaging-topology-operator) | `RabbitmqCluster`, `Vhost`, `User`, `Permission` |
| MariaDB | [mariadb-operator](https://github.com/mariadb-operator/mariadb-operator) | `MariaDB`, `Database`, `User`, `Grant` |
| Redis | [OT Redis Operator](https://github.com/OT-CONTAINER-KIT/redis-operator) | `Redis` (standalone) |
| Kafka | [Strimzi](https://strimzi.io) 1.x (`kafka.strimzi.io/v1`) | `Kafka` (KRaft), `KafkaNodePool`, `KafkaTopic`, `KafkaUser` |

Everything is keyed by name, so an environment's values file can add or override one entry. See
[`values.yaml`](values.yaml) for every field.

## Example

```yaml
externalSecrets:
  secretStoreRef:
    name: my-cluster-secret-store      # a ClusterSecretStore (or set kind: SecretStore)

postgres:
  app-postgres:
    storage:
      size: 10Gi
    roles:
      messaging_owner:
        login: false                   # group role that owns the database
      app_service:
        inRoles: [messaging_owner]     # inherits the owner's privileges
        password:
          remoteRef:
            key: team/app
            property: POSTGRES_PASSWORD
    databases:
      messaging:
        owner: messaging_owner

rabbitmq:
  app-rabbitmq:
    vhosts: [app]
    users:
      app-service:
        credentials:
          remoteRef:
            key: team/app
            property: RABBITMQ_PASSWORD
        permissions:
          app: { configure: ".*", write: ".*", read: ".*" }

redis:
  app-redis:
    password:
      remoteRef:
        key: team/app
        property: REDIS_PASSWORD
```

```yaml
mariadb:
  app-mariadb:
    databases:
      app: {}
    users:
      app_service:
        password:
          remoteRef:
            key: team/app
            property: MARIADB_PASSWORD
        grants:
          app: {}                      # ALL PRIVILEGES on app.*

kafka:
  app-kafka:
    replicas: 1
    topics:
      orders: { partitions: 3 }
      payments: {}
    users:
      app-service:                     # scram-sha-512
        password:
          remoteRef:
            key: team/app
            property: KAFKA_PASSWORD
```

Redis is reachable at `app-redis:6379`, the RabbitMQ cluster at `app-rabbitmq:5672`, MariaDB at `app-mariadb:3306`,
Kafka at `app-kafka-kafka-bootstrap:9092` (plain) and `:9093` (TLS), and PostgreSQL at `app-postgres-rw:5432`
(read-write) and `app-postgres-ro:5432` (read-only replicas).

## Credentials

Every login role and RabbitMQ user reads its password from a Secret with the keys `username` and `password`:

- `postgres.<cluster>.roles.<role>.password.secretName`, default `<cluster>-<role>` (type `kubernetes.io/basic-auth`)
- `rabbitmq.<cluster>.users.<user>.credentials.secretName`, default `<cluster>-<user>`. The Topology Operator
  only reads Secrets labelled `rabbitmq.com/topology-operator: "true"`; the chart's `ExternalSecret` sets it, so add
  it yourself if you create the Secret by hand.
- `redis.<name>.password.secretName`, default `<name>-password` (the operator reads its `password` key)
- `mariadb.<server>.users.<user>.password.secretName`, default `<server>-<user>` (the operator reads its `password`
  key). The root password is `rootPassword`, default `<server>-root`; without a `remoteRef` the operator generates it.
- `kafka.<cluster>.users.<user>.password.secretName` (scram-sha-512 users), default `<cluster>-<user>-password`.
  Without a `remoteRef` the User Operator generates the password and writes it to the Secret `<user>`.

With `externalSecrets.secretStoreRef.name` set, each one that has a `remoteRef` gets an `ExternalSecret`
(External Secrets Operator, `external-secrets.io/v1`) that builds the Secret: the username is the role or user name,
the password comes from the store. Without it, create the Secrets yourself.

### Connection strings for the application

`connections` gives each application **one** Secret with its connection settings, built from the **same** store
keys as the role and user it names, so each password lives in one place. The application lists that Secret in its
`envFrom`; changing a password in the store updates the role or user and the application's strings together.

```yaml
connections:
  app-service-data:                  # the Secret's name
    postgres:
      cluster: app-postgres
      role: app_service              # password from this role's password.remoteRef
      database: messaging
      key: DATABASE_URL              # Host=app-postgres-rw;Port=5432;Database=messaging;Username=...;Password=...
                                     # (format: keyvalue, the default; uri gives postgresql://app_service:...@...)
    rabbitmq:
      cluster: app-rabbitmq
      user: app-service              # password from this user's credentials.remoteRef
      vhost: app
      key: AMQP_URI                  # amqp://app-service:...@app-rabbitmq:5672/app
    redis:
      instance: app-redis            # password from this instance's password.remoteRef
      key: REDIS_URL                 # app-redis:6379,password=... (format: keyvalue, the default, for StackExchange.Redis;
                                     # uri gives redis://:...@app-redis:6379)
    mariadb:
      server: app-mariadb
      user: app_service              # password from this user's password.remoteRef
      database: app
      key: MARIADB_URL               # Server=app-mariadb;Port=3306;Database=app;User ID=app_service;Password=...
                                     # (format: keyvalue, the default, for MySqlConnector; uri gives mysql://...)
    kafka:
      cluster: app-kafka
      user: app-service              # a scram-sha-512 user with password.remoteRef
                                     # KAFKA_BOOTSTRAP_SERVERS, KAFKA_USERNAME, KAFKA_PASSWORD (keys: renames them)
```

Any part can be left out. The chart checks that the cluster, role or user, database, vhost and instance exist. In `uri`
and AMQP strings the password is URL-encoded; `keyvalue` inserts it as is, so use passwords without `;` or `,` there
(random hex is safe everywhere).

## Behaviour to know

- A database removed from values is **kept**: PostgreSQL `reclaimPolicy: retain` (set `delete` to drop it); MariaDB
  databases, users and grants `cleanupPolicy: Skip` (set `Delete`).
- Kafka's internal topics replicate to `min(replicas, 3)`, with `min.insync.replicas` 2 from three brokers and 1
  below, so a single-node cluster works. A topic name that is not a valid object name (upper case, `_`) gets a derived
  object name and `topicName`.
- Kafka users sign in only on a listener with matching `authentication`; the default listeners have none. ACLs need
  `spec.kafka.authorization`.
- `spec` on a cluster passes any other operator field through and wins over the chart's fields.
- Names are checked: PostgreSQL roles and databases are lower-case letters, digits and `_`; a permission's vhost must
  be listed in `vhosts`; a MariaDB grant's database must be listed in `databases` (or be `*`); Kafka topics are
  letters, digits, `.`, `_` and `-`.
- Object names are derived from the cluster and entry names, e.g. `app-rabbitmq-user-app-service`.
- Argo CD creates the objects in sync waves: the clusters and every ExternalSecret (wave 0), then vhosts, users,
  databases and topics (wave 1), then permissions and grants (wave 2). The operators don't retry promptly when a dependency is missing
  (a Permission created before its User stays failed for minutes), so each wave waits for the one before. Argo CD
  waits only for objects it can judge healthy: it needs health checks for `rabbitmq.com` Vhost, User, Permission
  and `postgresql.cnpg.io` Cluster, Database (built in: only RabbitmqCluster). The Strimzi (`Kafka`, `KafkaTopic`,
  `KafkaUser`) and mariadb-operator (`MariaDB`, `Database`, `User`, `Grant`) kinds have built-in checks.
