@echo off
chcp 65001 >nul
title ADB Monitor - Installer / Instalator
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
