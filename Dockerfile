# Build dependencies in one stage, copy only what we need into a clean image.
FROM python:3.12-slim AS build
WORKDIR /app
COPY app/requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

FROM python:3.12-slim
# Run as a non-root user.
RUN useradd -r -u 10001 app
WORKDIR /app
COPY --from=build /install /usr/local
COPY app/ ./app/
USER 10001
EXPOSE 8000
ENTRYPOINT ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
