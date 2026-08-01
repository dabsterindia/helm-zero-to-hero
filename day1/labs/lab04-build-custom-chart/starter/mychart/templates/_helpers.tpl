{{/*
TASK 1a: Fully qualified app name.
Combine .Release.Name and .Chart.Name with a "-", lowercase it, and make
sure it never exceeds 63 characters (Kubernetes DNS label limit) with no
trailing "-".
Hint: printf "%s-%s" | lower | trunc 63 | trimSuffix "-"
*/}}
{{- define "mychart.fullname" -}}
{{- /* TODO: implement */ -}}
{{- end -}}

{{/*
TASK 1b: Standard recommended Kubernetes labels.
Should include: helm.sh/chart, app.kubernetes.io/managed-by,
app.kubernetes.io/version, plus everything from mychart.selectorLabels below.
Hint: use {{ include "mychart.selectorLabels" . }} inside this define to avoid duplication.
*/}}
{{- define "mychart.labels" -}}
{{- /* TODO: implement */ -}}
{{- end -}}

{{/*
TASK 1c: Selector labels only — app.kubernetes.io/name + app.kubernetes.io/instance.
These must NEVER change across upgrades (they're used in immutable selector fields),
so keep this separate from the full label set above.
*/}}
{{- define "mychart.selectorLabels" -}}
{{- /* TODO: implement */ -}}
{{- end -}}
