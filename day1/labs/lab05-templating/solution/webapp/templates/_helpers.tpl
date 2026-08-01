{{- define "webapp.fullname" -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | lower | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/* EXERCISE 5: full image reference built once, shared by deployment.yaml + configmap.yaml */}}
{{- define "webapp.imageRef" -}}
{{- printf "%s/%s:%s" .Values.image.registry .Values.image.repository (.Values.image.tag | default .Chart.AppVersion) -}}
{{- end -}}
