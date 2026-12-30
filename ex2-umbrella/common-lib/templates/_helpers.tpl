{{/* 1. Standard labels */}}
{{- define "common-lib.labels" -}}
app: {{ .Chart.Name }}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | default .Chart.Version | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
team: {{ .Values.team | default "platform" }}
cost-center: {{ .Values.costCenter | default "cc-100" }}
environment: {{ .Values.global.env | default "dev" }}
company: my-org
{{- end -}}

{{/* 2. Pod anti-affinity */}}
{{- define "common-lib.podantiaffinity" -}}
podAntiAffinity:
  preferredDuringSchedulingIgnoredDuringExecution:
    - weight: 100
      podAffinityTerm:
        labelSelector:
          matchExpressions:
            - key: app
              operator: In
              values:
                - {{ .Chart.Name }}
        topologyKey: kubernetes.io/hostname
{{- end -}}

{{/* 3. Deployment template */}}
{{- define "common-lib.deployment" -}}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-{{ .Chart.Name }}
  labels:
    {{- include "common-lib.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicas | default 1 }}
  selector:
    matchLabels:
      app: {{ .Chart.Name }}
      app.kubernetes.io/instance: {{ .Release.Name }}
  template:
    metadata:
      labels:
        {{- include "common-lib.labels" . | nindent 8 }}
    spec:
      affinity:
        {{- include "common-lib.podantiaffinity" . | nindent 8 }}
      topologySpreadConstraints:
        - maxSkew: 1
          topologyKey: kubernetes.io/hostname
          whenUnsatisfiable: ScheduleAnyway
          labelSelector:
            matchLabels:
              app: {{ .Chart.Name }}
      containers:
        - name: {{ .Chart.Name }}
          image: {{ .Values.image | quote }}
          ports:
            - containerPort: {{ .Values.containerPort | default 8080 }}
          {{- if .Values.env }}
          env:
            {{- toYaml .Values.env | nindent 12 }}
          {{- end }}
          livenessProbe:
            httpGet:
              path: {{ (.Values.probes).livenessPath | default "/healthz" }}
              port: {{ .Values.containerPort | default 8080 }}
            initialDelaySeconds: 10
            periodSeconds: 15
          readinessProbe:
            httpGet:
              path: {{ (.Values.probes).readinessPath | default "/ready" }}
              port: {{ .Values.containerPort | default 8080 }}
            initialDelaySeconds: 5
            periodSeconds: 10
          resources:
            limits:
              cpu: {{ (.Values.resources).cpu | default "200m" | quote }}
              memory: {{ (.Values.resources).memory | default "256Mi" | quote }}
            requests:
              cpu: "100m"
              memory: "128Mi"
{{- end -}}

{{/* 4. Service template */}}
{{- define "common-lib.service" -}}
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-{{ .Chart.Name }}
  labels:
    {{- include "common-lib.labels" . | nindent 4 }}
spec:
  type: ClusterIP
  selector:
    app: {{ .Chart.Name }}
    app.kubernetes.io/instance: {{ .Release.Name }}
  ports:
    - port: {{ .Values.servicePort | default 80 }}
      targetPort: {{ .Values.containerPort | default 8080 }}
{{- end -}}

{{/* 5. NetworkPolicy template */}}
{{- define "common-lib.networkpolicy" -}}
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: {{ .Release.Name }}-{{ .Chart.Name }}-netpol
  labels:
    {{- include "common-lib.labels" . | nindent 4 }}
spec:
  podSelector:
    matchLabels:
      app: {{ .Chart.Name }}
      app.kubernetes.io/instance: {{ .Release.Name }}
  policyTypes:
    - Ingress
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              role: frontend
{{- end -}}
