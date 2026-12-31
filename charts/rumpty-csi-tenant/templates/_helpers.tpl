{{- define "rumpty-csi-tenant.labels" -}}
app.kubernetes.io/part-of: rumpty-csi
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/version: {{ .Chart.AppVersion | trunc 12 | quote }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{- define "rumpty-csi-tenant.image" -}}
{{- if .digest -}}
{{ .repository }}:{{ .tag }}@{{ .digest }}
{{- else -}}
{{ .repository }}:{{ .tag }}
{{- end -}}
{{- end -}}

{{- define "rumpty-csi-tenant.controllerSubject" -}}
{{- $id := .Values.controllerIdentity -}}
{{- if eq $id.kind "User" }}
- apiGroup: rbac.authorization.k8s.io
  kind: User
  name: {{ required "controllerIdentity.name is required" $id.name | quote }}
{{- else if eq $id.kind "ServiceAccount" }}
- kind: ServiceAccount
  name: {{ required "controllerIdentity.name is required" $id.name | quote }}
  namespace: {{ required "controllerIdentity.namespace is required for a ServiceAccount" $id.namespace | quote }}
{{- else }}
{{- fail "controllerIdentity.kind must be User or ServiceAccount" }}
{{- end }}
{{- end -}}
