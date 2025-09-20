FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY recover_orin.py .

CMD ["python", "recover_orin.py"]
