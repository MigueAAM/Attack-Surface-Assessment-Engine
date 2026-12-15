# syntax=docker/dockerfile:1

# ---- Stage 1: build the React dashboard ----
FROM node:22-alpine AS frontend
WORKDIR /build
COPY Auto-Pentest/phase5_dashboard/frontend/package*.json ./
RUN npm ci --no-audit --no-fund
COPY Auto-Pentest/phase5_dashboard/frontend/ ./
RUN npm run build

# ---- Stage 2: API + static frontend ----
FROM python:3.12-slim
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
RUN apt-get update \
    && apt-get install -y --no-install-recommends nmap wkhtmltopdf \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY Requirements.txt .
# python-nmap 0.7.1 does not build under build isolation with recent setuptools.
RUN pip install --no-cache-dir "setuptools<70" wheel \
    && pip install --no-cache-dir --no-build-isolation -r Requirements.txt
COPY Auto-Pentest/config.py Auto-Pentest/run_pipeline.py ./
COPY Auto-Pentest/phase1_recon ./phase1_recon
# The code imports `phase2_correlation`; the repo folder is `phase2_correlator`.
COPY Auto-Pentest/phase2_correlator ./phase2_correlation
COPY Auto-Pentest/phase3_validation ./phase3_validation
COPY Auto-Pentest/phase4_reporting ./phase4_reporting
COPY Auto-Pentest/phase5_dashboard/backend ./phase5_dashboard/backend
COPY --from=frontend /build/dist ./frontend_dist
RUN useradd --create-home app && mkdir -p data && chown -R app /app
USER app
ENV PORT=8000
EXPOSE 8000
CMD ["sh", "-c", "uvicorn phase5_dashboard.backend.main:app --host 0.0.0.0 --port ${PORT}"]
