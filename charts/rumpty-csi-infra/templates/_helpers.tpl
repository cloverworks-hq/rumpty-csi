{{- define "rumpty-csi-infra.name" -}}
{{- printf "csi-%s" (include "rumpty-csi-infra.clusterUID" .) -}}
{{- end -}}

{{- define "rumpty-csi-infra.clusterUID" -}}
{{- required "clusterUID is required" .Values.clusterUID -}}
{{- end -}}

{{- define "rumpty-csi-infra.labels" -}}
app.kubernetes.io/name: rumpty-csi-controller
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: rumpty-csi
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/version: {{ .Chart.AppVersion | trunc 12 | quote }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
rumptycloud.com/cluster-uid: {{ include "rumpty-csi-infra.clusterUID" . | quote }}
rumptycloud.com/resource: csi-controller
{{- end -}}

{{- define "rumpty-csi-infra.selectorLabels" -}}
app.kubernetes.io/name: rumpty-csi-controller
app.kubernetes.io/instance: {{ .Release.Name }}
rumptycloud.com/cluster-uid: {{ include "rumpty-csi-infra.clusterUID" . | quote }}
{{- end -}}

{{- define "rumpty-csi-infra.image" -}}
{{- if .digest -}}
{{ .repository }}:{{ .tag }}@{{ .digest }}
{{- else -}}
{{ .repository }}:{{ .tag }}
{{- end -}}
{{- end -}}

{{- define "rumpty-csi-infra.enforcement" -}}
allowAll: false
allowDefault: false
allowList:
{{- range .Values.allowedInfraStorageClasses }}
  - {{ . | quote }}
{{- end }}
{{- end -}}

{{- define "rumpty-csi-infra.kubeconfigSecret" -}}
{{- default (printf "%s-tenant-kubeconfig" (include "rumpty-csi-infra.name" .)) .Values.tenantKubeconfig.secretName -}}
{{- end -}}
