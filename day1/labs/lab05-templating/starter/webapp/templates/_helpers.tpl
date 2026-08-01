{{- define "webapp.fullname" -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | lower | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
EXERCISE 5: Define "webapp.imageRef" here.
It should take the root context (".") and return a single string:
  "<registry>/<repository>:<tag-or-appVersion>"
built from .Values.image.* and .Chart.AppVersion. You'll call it via
`include` from both deployment.yaml and configmap.yaml.
*/}}
