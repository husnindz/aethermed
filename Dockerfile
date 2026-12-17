# ==============================================================================
# Lightweight Multi-stage Dockerfile for Render Free Tier (512 MB RAM)
# Uses ONNX Runtime instead of PyTorch while keeping full SHAP PermutationExplainer
# ==============================================================================

# Stage 1: Build React 19 + Tailwind v4 Frontend
FROM node:20-alpine AS frontend-builder
WORKDIR /app/frontend

COPY frontend/package*.json ./
RUN npm ci

COPY frontend/ ./
RUN npm run build

# Stage 2: Lightweight Python Backend with FastAPI, ONNX Runtime & SHAP
FROM python:3.11-slim AS production

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    USE_ONNX=1 \
    OMP_NUM_THREADS=1 \
    OPENBLAS_NUM_THREADS=1 \
    MKL_NUM_THREADS=1 \
    PORT=10000 \
    HOST=0.0.0.0

WORKDIR /app

COPY backend/requirements-render.txt ./backend/requirements-render.txt
RUN pip install --no-cache-dir -r ./backend/requirements-render.txt

COPY backend/ ./backend/
COPY models/ ./models/
COPY --from=frontend-builder /app/frontend/dist ./frontend/dist

RUN useradd -m -u 1000 user && \
    chown -R user:user /app
USER user

EXPOSE 10000

CMD ["sh", "-c", "python -m uvicorn backend.app.main:app --host 0.0.0.0 --port ${PORT:-10000}"]
