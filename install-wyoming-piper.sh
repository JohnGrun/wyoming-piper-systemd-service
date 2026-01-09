#!/usr/bin/env bash
set -euo pipefail

APP_DIR="/opt/wyoming-piper"
SERVICE_FILE="/etc/systemd/system/wyoming-piper.service"
USER="wyoming"
GROUP="wyoming"

echo "==> Ensuring wyoming system user exists..."
if ! id -u "$USER" >/dev/null 2>&1; then
  useradd --system --no-create-home --shell /usr/sbin/nologin "$USER"
fi

echo "==> Creating app directory at $APP_DIR..."
mkdir -p "$APP_DIR"
cd "$APP_DIR"

echo "==> Creating virtual environment..."
if [ ! -d venv ]; then
  python3 -m venv venv
fi

if [ ! -x venv/bin/pip ]; then
  echo "❌ ERROR: venv did not create pip. Exiting."
  exit 1
fi

echo "==> Upgrading pip and installing wyoming-piper..."
venv/bin/pip install --upgrade pip
venv/bin/pip install wyoming-piper

echo "==> Setting permissions..."
chown -R "$USER:$GROUP" "$APP_DIR"

echo "==> Creating systemd service at $SERVICE_FILE..."
cat > "$SERVICE_FILE" <<'EOF'
[Unit]
Description=Wyoming Piper TTS Service
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=wyoming
Group=wyoming
WorkingDirectory=/opt/wyoming-piper
Environment="PATH=/opt/wyoming-piper/venv/bin"
ExecStart=/opt/wyoming-piper/venv/bin/wyoming-piper --uri tcp://0.0.0.0:10400 --voice en_US-lessac-medium --data-dir /opt/wyoming-piper
Restart=on-failure
RestartSec=5
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
EOF

echo "==> Reloading systemd and enabling service..."
systemctl daemon-reload
systemctl enable wyoming-piper
systemctl restart wyoming-piper

echo "==> Checking status..."
systemctl status wyoming-piper --no-pager || true

echo "✔ Wyoming Piper installation complete!"
