{{- define "notes-api.fullname" -}}
{{- printf "%s-notes-api" .Release.Name | lower | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "notes-api.labels" -}}
app.kubernetes.io/name: notes-api
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}
