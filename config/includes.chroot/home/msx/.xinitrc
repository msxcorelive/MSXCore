#!/bin/sh
# Sesion grafica minima: solo openbox + openMSX
xset s off || true
xset -dpms || true
xset s noblank || true
exec openbox-session
