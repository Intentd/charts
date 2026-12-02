{{/*
Common labels.
Usage: {{ include "data-services.labels" (dict "name" $name "component" "postgres" "root" $) }}
*/}}
{{- define "data-services.labels" -}}
app.kubernetes.io/name: {{ .name }}
app.kubernetes.io/component: {{ .component }}
app.kubernetes.io/part-of: data-services
app.kubernetes.io/managed-by: {{ .root.Release.Service }}
{{- end -}}

{{/*
A Kubernetes object name from parts: lower case, anything but [a-z0-9-] becomes "-".
Usage: {{ include "data-services.objectName" (list $cluster $role) }}
*/}}
{{- define "data-services.objectName" -}}
{{- regexReplaceAll "[^a-z0-9-]+" (join "-" . | lower) "-" | trimAll "-" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
An ExternalSecret that builds a credentials Secret: a fixed username and a password read from the secret store.
Rendered only when the credential has a remoteRef and externalSecrets.secretStoreRef.name is set.
Usage: {{ include "data-services.credentialsExternalSecret" (dict "root" $ "name" $secretName "username" $user
         "credential" $cred "type" "kubernetes.io/basic-auth" "component" "postgres" "labels" $labels) }}
"labels" (optional) are set on the Secret it creates.
*/}}
{{- define "data-services.credentialsExternalSecret" -}}
{{- $store := .root.Values.externalSecrets.secretStoreRef | default dict }}
{{- $ref := .credential.remoteRef | default dict }}
{{- if and $ref.key $store.name }}
---
apiVersion: external-secrets.io/v1
kind: ExternalSecret
metadata:
  name: {{ .name }}
  labels:
    {{- include "data-services.labels" (dict "name" .name "component" .component "root" .root) | nindent 4 }}
spec:
  refreshInterval: {{ .root.Values.externalSecrets.refreshInterval | default "1h" }}
  secretStoreRef:
    name: {{ $store.name }}
    kind: {{ $store.kind | default "ClusterSecretStore" }}
  target:
    name: {{ .name }}
    creationPolicy: Owner
    template:
      type: {{ .type }}
      {{- with .labels }}
      metadata:
        labels:
          {{- toYaml . | nindent 10 }}
      {{- end }}
      data:
        username: {{ .username | quote }}
        password: {{ "{{ .password }}" | quote }}
  data:
    - secretKey: password
      remoteRef:
        key: {{ $ref.key }}
        {{- with $ref.property }}
        property: {{ . }}
        {{- end }}
{{- end }}
{{- end -}}
