"""Envío del enlace de recuperación de contraseña (ADR-0011).

Si no hay SMTP configurado no se envía nada; en `entorno=desarrollo` el enlace
se escribe en el log para poder probar el flujo. Nunca se registra en
producción.
"""

import asyncio
import logging
import smtplib
from email.message import EmailMessage

from app.core.config import obtener_configuracion

logger = logging.getLogger(__name__)


def _enviar_smtp(destino: str, asunto: str, cuerpo: str) -> None:
    cfg = obtener_configuracion()
    mensaje = EmailMessage()
    mensaje["From"] = cfg.smtp_remitente
    mensaje["To"] = destino
    mensaje["Subject"] = asunto
    mensaje.set_content(cuerpo)
    with smtplib.SMTP(cfg.smtp_host, cfg.smtp_puerto, timeout=15) as servidor:
        servidor.starttls()
        if cfg.smtp_usuario:
            servidor.login(cfg.smtp_usuario, cfg.smtp_contrasena or "")
        servidor.send_message(mensaje)


async def enviar_recuperacion(destino: str, token: str) -> None:
    cfg = obtener_configuracion()
    enlace = f"{cfg.url_recuperacion}{token}"
    if not cfg.smtp_host:
        if cfg.entorno == "desarrollo":
            logger.info("SMTP sin configurar; enlace de recuperación: %s", enlace)
        else:
            logger.warning("SMTP sin configurar; no se envió la recuperación")
        return
    cuerpo = (
        "Recibimos una solicitud para restablecer tu contraseña de SIMERT Digital.\n\n"
        f"Abre este enlace en tu teléfono (vence en 30 minutos):\n{enlace}\n\n"
        "Si no lo pediste, ignora este correo."
    )
    try:
        await asyncio.to_thread(
            _enviar_smtp, destino, "SIMERT Digital: restablecer contraseña", cuerpo
        )
    except (OSError, smtplib.SMTPException):
        logger.exception("No se pudo enviar el correo de recuperación")
